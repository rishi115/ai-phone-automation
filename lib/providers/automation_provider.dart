import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/action_model.dart';
import '../services/ai_brain.dart';
import '../services/platform_bridge.dart';

/// Log entry for the live log view.
class LogEntry {
  final DateTime timestamp;
  final String message;
  final LogLevel level;

  const LogEntry({
    required this.timestamp,
    required this.message,
    this.level = LogLevel.info,
  });
}

enum LogLevel { info, action, error, success }

/// State for the automation loop.
class AutomationState {
  final bool isRunning;
  final bool isThinking;
  final String goal;
  final List<LogEntry> logs;
  final int stepCount;
  final List<int>? latestScreenshot;

  const AutomationState({
    this.isRunning = false,
    this.isThinking = false,
    this.goal = '',
    this.logs = const [],
    this.stepCount = 0,
    this.latestScreenshot,
  });

  AutomationState copyWith({
    bool? isRunning,
    bool? isThinking,
    String? goal,
    List<LogEntry>? logs,
    int? stepCount,
    List<int>? latestScreenshot,
  }) {
    return AutomationState(
      isRunning: isRunning ?? this.isRunning,
      isThinking: isThinking ?? this.isThinking,
      goal: goal ?? this.goal,
      logs: logs ?? this.logs,
      stepCount: stepCount ?? this.stepCount,
      latestScreenshot: latestScreenshot ?? this.latestScreenshot,
    );
  }
}

class AutomationNotifier extends StateNotifier<AutomationState> {
  final AiBrain _brain = AiBrain();
  final PlatformBridge _bridge = PlatformBridge();
  bool _shouldStop = false;

  AutomationNotifier() : super(const AutomationState());

  void _log(String message, [LogLevel level = LogLevel.info]) {
    final entry = LogEntry(
      timestamp: DateTime.now(),
      message: message,
      level: level,
    );
    state = state.copyWith(logs: [...state.logs, entry]);
  }

  /// Check if any automation engine is available.
  Future<bool> checkEngineStatus() async {
    try {
      final rooted = await _bridge.isRooted();
      if (rooted) {
        _log('Root access detected — using libsu engine', LogLevel.success);
        return true;
      }
    } catch (_) {}

    try {
      final a11y = await _bridge.isAccessibilityEnabled();
      if (a11y) {
        _log('Accessibility service enabled', LogLevel.success);
        return true;
      }
    } catch (_) {}

    _log('No engine available. Enable accessibility service in Settings.', LogLevel.error);
    return false;
  }

  /// Open accessibility settings.
  Future<void> openAccessibilitySettings() async {
    try {
      await _bridge.openAccessibilitySettings();
      _log('Opened accessibility settings — enable "AI Phone Automation"');
    } catch (e) {
      _log('Could not open settings: $e', LogLevel.error);
    }
  }

  /// Start the automation feedback loop.
  Future<void> start(String goal) async {
    if (goal.trim().isEmpty) return;

    _shouldStop = false;
    _brain.reset();
    state = AutomationState(isRunning: true, goal: goal);
    _log('Starting: "$goal"');

    // Check engine availability first
    final engineReady = await checkEngineStatus();
    if (!engineReady) {
      _log('Cannot start — no automation engine. Tap the settings icon to enable accessibility.', LogLevel.error);
      state = state.copyWith(isRunning: false);
      return;
    }

    // Minimize our app so the AI sees the actual device screen
    _log('Minimizing app...');
    try {
      await _bridge.minimizeApp();
      await Future.delayed(const Duration(milliseconds: 1000));
    } catch (_) {}

    try {
      int consecutiveErrors = 0;

      for (var step = 1; step <= AiBrain.maxSteps; step++) {
        if (_shouldStop) {
          _log('Stopped by user.', LogLevel.info);
          break;
        }

        state = state.copyWith(stepCount: step);
        _log('Step $step — capturing screenshot...');

        // 1. Capture screenshot (with retries)
        dynamic screenshot;
        for (var attempt = 1; attempt <= 3; attempt++) {
          try {
            screenshot = await _bridge.takeScreenshot().timeout(
              const Duration(seconds: 8),
              onTimeout: () => throw Exception('Screenshot timed out'),
            );
            break;
          } catch (e) {
            _log('Screenshot attempt $attempt failed: $e', LogLevel.error);
            if (attempt == 3) {
              _log('All screenshot attempts failed, stopping.', LogLevel.error);
              state = state.copyWith(isRunning: false);
              return;
            }
            await Future.delayed(const Duration(milliseconds: 500));
          }
        }

        state = state.copyWith(latestScreenshot: screenshot.toList());

        // 2. Get UI tree for the AI (text-only model)
        String? uiTree;
        try {
          uiTree = await _bridge.getUiTree();
        } catch (_) {
          _log('Could not read UI tree, continuing without it');
        }

        // Auto-wait if UI tree is very small — screen is likely still loading
        if (_isScreenLoading(uiTree)) {
          _log('Screen appears to be loading — waiting...', LogLevel.info);
          await Future.delayed(const Duration(milliseconds: 2500));
          // Re-fetch after wait
          try {
            uiTree = await _bridge.getUiTree();
          } catch (_) {}
        }

        // 3. Ask AI Brain for next action
        _log('Thinking...');
        state = state.copyWith(isThinking: true);
        AutomationAction action;
        try {
          action = await _brain.decideNextAction(
            screenshot: screenshot,
            goal: goal,
            uiTree: uiTree,
          );
          state = state.copyWith(isThinking: false);
          consecutiveErrors = 0;
        } catch (e) {
          state = state.copyWith(isThinking: false);
          consecutiveErrors++;
          _log('AI error ($consecutiveErrors/3): $e', LogLevel.error);
          if (consecutiveErrors >= 3) {
            _log('Too many consecutive errors, stopping.', LogLevel.error);
            break;
          }
          await Future.delayed(Duration(seconds: 3 * consecutiveErrors));
          continue;
        }

        _log('Action: $action', LogLevel.action);

        // 4. Check if done
        if (action.type == 'done') {
          _log('Goal complete: ${action.summary}', LogLevel.success);
          break;
        }

        // 4b. Wait action — screen is loading
        if (action.type == 'wait') {
          _log('Waiting for screen to load...', LogLevel.info);
          await Future.delayed(const Duration(milliseconds: 3000));
          continue;
        }

        // 5. Execute the action
        try {
          final success = await _bridge.performAction(action);
          if (!success) {
            _log('Action failed: $action', LogLevel.error);
          }
        } catch (e) {
          _log('Action execution error: $e', LogLevel.error);
        }

        // 6. Wait for UI to settle — longer for actions that trigger loading
        final waitMs = _waitTimeForAction(action);
        await Future.delayed(Duration(milliseconds: waitMs));
      }
    } catch (e) {
      _log('Fatal error: $e', LogLevel.error);
    }

    state = state.copyWith(isRunning: false);
  }

  void stop() {
    if (!state.isRunning) return;
    _shouldStop = true;
    _log('Stop requested by user.', LogLevel.info);
  }

  /// Returns how long to wait after an action based on what it likely triggers.
  int _waitTimeForAction(AutomationAction action) {
    switch (action.type) {
      case 'tap':
        return 2500;
      case 'type':
        return 1000;
      case 'swipe':
        return 800;
      case 'back':
      case 'home':
        return 1200;
      default:
        return 1500;
    }
  }

  /// Returns true if the UI tree looks like a loading/transitioning screen.
  bool _isScreenLoading(String? uiTree) {
    if (uiTree == null || uiTree.isEmpty) return true;
    // Very short tree = almost nothing rendered yet
    if (uiTree.length < 300) return true;
    // Loading keywords in the tree
    final lower = uiTree.toLowerCase();
    if (lower.contains('"loading"') ||
        lower.contains('"please wait"') ||
        lower.contains('progressbar') ||
        lower.contains('loadingview') ||
        lower.contains('skeletonview')) return true;
    return false;
  }

  void clearLogs() {
    state = const AutomationState();
  }
}

final automationProvider =
    StateNotifierProvider<AutomationNotifier, AutomationState>(
  (ref) => AutomationNotifier(),
);
