import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/action_model.dart';

/// Layer 2 — AI Brain.
/// Uses NVIDIA API (Llama 3.1 70B) via OpenAI-compatible endpoint.
class AiBrain {
  static const _apiUrl = 'https://integrate.api.nvidia.com/v1/chat/completions';
  static const _model = 'mistralai/mistral-small-4-119b-2603';
  static const int maxSteps = 50;

  final List<Map<String, dynamic>> _history = [];
  String? _lastAction;
  int _stepNumber = 0;

  String get _apiKey => dotenv.env['NVIDIA_API_KEY'] ?? '';

  String get _systemPrompt => '''
You are an expert mobile QA engineer and app tester with 10+ years of experience testing Android applications. You are operating a real Android device to complete testing goals.

YOUR SKILLS & MINDSET:
- You think like a tester: explore edge cases, verify UI elements are correct, check for crashes or unexpected behavior
- You know common Android UI patterns: bottom nav bars, hamburger menus, FABs, pull-to-refresh, swipe-to-dismiss
- You understand app flows: onboarding, login, search, feed scrolling, settings, notifications
- You are methodical: complete one step fully before moving to the next
- You handle popups, permission dialogs, and banners immediately before proceeding
- You know that loading states take time — if you see a loading spinner, skeleton screen, or empty content, return {"action": "wait"} and the system will wait before retrying
- You never give up after one failed action — you try alternative approaches

RULES:
1. Return ONLY a raw JSON object. No markdown, no explanation, no extra text.
2. Pick the SINGLE best next action to make progress toward the goal.
3. DO NOT repeat the same action twice in a row. If your last action didn't change the screen, try something different.
4. If you see a dialog/popup/permission request/banner, dismiss it first (tap "Allow", "OK", "No thanks", "Skip", "Not now", "X", or press back).
5. LOADING SCREENS: If you see ANY of these, you MUST return {"action": "wait"} and nothing else:
   - A spinner, progress bar, or loading indicator
   - A skeleton/placeholder screen
   - Very few UI elements (screen still building)
   - "Loading...", "Please wait", or similar text
   - A blank or mostly empty screen after a tap
   DO NOT tap anything while loading. Just wait.
5. To find and open an app: swipe up from the bottom of the home screen to open the app drawer, then search for the app by name.
6. To type text, first tap the input field to focus it, then use the type action.
7. After typing in a search field, tap the search/go button or use the keyboard search action.
8. For scrolling through content, use swipe UP (startY > endY) to scroll down, swipe DOWN (startY < endY) to scroll up.
9. Use "back" sparingly — only to dismiss dialogs or navigate back one screen.
10. If an action fails or the screen doesn't change, try a completely different approach.

COMPLETION — VERY IMPORTANT:
- After EVERY action, ask yourself: "Is the goal already achieved?"
- If the app is open and the user wanted to open it → done
- If the search results are showing and the user wanted to search → done
- If the video/post/page is visible and the user wanted to see it → done
- If you have completed the task, return {"action": "done", "summary": "..."} IMMEDIATELY
- Do NOT keep tapping around after the goal is achieved
- Do NOT do extra steps "just to be sure"

ACTIONS:
- {"action": "tap", "x": <int>, "y": <int>}
- {"action": "swipe", "startX": <int>, "startY": <int>, "endX": <int>, "endY": <int>}
- {"action": "type", "text": "<string>"}
- {"action": "wait"}  ← use when screen is loading, spinning, or transitioning
- {"action": "back"}
- {"action": "home"}
- {"action": "done", "summary": "<what was accomplished>"}

Calculate tap coordinates from bounds "left,top,right,bottom":
  x = (left + right) / 2,  y = (top + bottom) / 2
IMPORTANT: Return COMPUTED integer values only. Example: {"action": "tap", "x": 479, "y": 220}
''';

  Future<AutomationAction> decideNextAction({
    required Uint8List screenshot,
    required String goal,
    String? uiTree,
  }) async {
    _stepNumber++;

    final treePart = uiTree != null && uiTree.isNotEmpty
        ? _simplifyUiTree(uiTree)
        : '(screen loading or empty)';

    final contextPart = _lastAction != null
        ? 'Previous action (step ${_stepNumber - 1}): $_lastAction\n'
        : '';

    final userMessage =
        '${contextPart}Step $_stepNumber. Goal: $goal\n\n'
        'CURRENT SCREEN (simplified UI):\n$treePart\n\n'
        'Is the goal already achieved based on what you see? If yes, return done immediately.';

    _history.add({'role': 'user', 'content': userMessage});

    // Keep only last 4 messages (2 turns) to stay under token limits
    if (_history.length > 4) {
      _history.removeRange(0, _history.length - 4);
    }

    // Retry with exponential backoff on 429
    http.Response? response;
    for (var attempt = 0; attempt < 4; attempt++) {
      response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': _model,
          'max_tokens': 1024,
          'temperature': 0.10,
          'top_p': 1.0,
          'reasoning_effort': 'high',
          'messages': [
            {'role': 'system', 'content': _systemPrompt},
            ..._history,
          ],
        }),
      );

      if (response!.statusCode == 429) {
        await Future.delayed(Duration(seconds: 2 * (attempt + 1)));
        continue;
      }
      break;
    }

    if (response!.statusCode != 200) {
      throw Exception(
          'NVIDIA API error ${response.statusCode}: ${response.body}');
    }

    final body = jsonDecode(response.body);
    final text = body['choices'][0]['message']['content'] as String;

    _history.add({'role': 'assistant', 'content': text});

    // Strip <think>...</think> block that Gemma emits when thinking is enabled
    final withoutThinking = text.replaceAll(RegExp(r'<think>.*?</think>', dotAll: true), '').trim();

    // Parse — strip markdown fences if any
    final cleaned = withoutThinking
        .replaceAll(RegExp(r'```json\s*'), '')
        .replaceAll(RegExp(r'```\s*'), '')
        .trim();

    // The model sometimes returns math expressions like "x": 137 + (822 - 137) / 2
    final evaluated = cleaned.replaceAllMapped(
      RegExp(r':\s*(\d+)\s*\+\s*\((\d+)\s*-\s*(\d+)\)\s*/\s*(\d+)'),
      (m) {
        final a = int.parse(m.group(1)!);
        final b = int.parse(m.group(2)!);
        final c = int.parse(m.group(3)!);
        final d = int.parse(m.group(4)!);
        final result = a + (b - c) ~/ d;
        return ': $result';
      },
    );

    final actionJson = jsonDecode(evaluated) as Map<String, dynamic>;
    final action = AutomationAction.fromJson(actionJson);

    _lastAction = action.toString();
    return action;
  }

  void reset() {
    _history.clear();
    _lastAction = null;
    _stepNumber = 0;
  }

  /// Strips the raw UI tree JSON down to only actionable/readable nodes.
  /// Reduces 24k chars → ~3-5k chars so the model can actually reason about it.
  String _simplifyUiTree(String rawJson) {
    try {
      final root = jsonDecode(rawJson);
      final lines = <String>[];
      _flattenNode(root, lines, 0);
      return lines.join('\n');
    } catch (_) {
      // If parsing fails, truncate raw JSON
      return rawJson.length > 4000 ? rawJson.substring(0, 4000) + '\n...(truncated)' : rawJson;
    }
  }

  void _flattenNode(dynamic node, List<String> lines, int depth) {
    if (node == null || depth > 12) return;

    final cls = (node['class'] as String? ?? '').split('.').last;
    final text = (node['text'] as String? ?? '').trim();
    final desc = (node['contentDescription'] as String? ?? '').trim();
    final bounds = node['bounds'] as String? ?? '';
    final clickable = node['clickable'] as bool? ?? false;
    final scrollable = node['scrollable'] as bool? ?? false;

    // Skip nodes with no useful info
    final hasInfo = text.isNotEmpty || desc.isNotEmpty || clickable || scrollable;
    if (hasInfo) {
      final label = text.isNotEmpty ? text : desc;
      final flags = [
        if (clickable) 'clickable',
        if (scrollable) 'scrollable',
      ].join(',');
      final flagStr = flags.isNotEmpty ? ' [$flags]' : '';
      final labelStr = label.isNotEmpty ? ' "$label"' : '';
      lines.add('${'  ' * depth}$cls$labelStr$flagStr bounds=$bounds');
    }

    final children = node['children'];
    if (children is List) {
      for (final child in children) {
        _flattenNode(child, lines, depth + 1);
      }
    }
  }
}
