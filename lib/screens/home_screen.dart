import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/automation_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _goalController = TextEditingController();

  @override
  void dispose() {
    _goalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final automation = ref.watch(automationProvider);
    final notifier = ref.read(automationProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Phone Automation'),
        actions: [
          IconButton(
            icon: const Icon(Icons.accessibility_new),
            onPressed: () => ref.read(automationProvider.notifier).openAccessibilitySettings(),
            tooltip: 'Open Accessibility Settings',
          ),
          if (automation.logs.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () {
                final text = automation.logs.map((log) {
                  final time =
                      '${log.timestamp.hour.toString().padLeft(2, '0')}:${log.timestamp.minute.toString().padLeft(2, '0')}:${log.timestamp.second.toString().padLeft(2, '0')}';
                  return '[$time] ${log.message}';
                }).join('\n');
                Clipboard.setData(ClipboardData(text: text));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Logs copied to clipboard'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
              tooltip: 'Copy all logs',
            ),
          if (automation.logs.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => notifier.clearLogs(),
              tooltip: 'Clear logs',
            ),
        ],
      ),
      body: Column(
        children: [
          // Goal input
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _goalController,
                    enabled: !automation.isRunning,
                    decoration: const InputDecoration(
                      hintText: 'e.g. "Open Instagram and like the first 3 posts"',
                      labelText: 'Goal',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (v) => _start(notifier),
                  ),
                ),
                const SizedBox(width: 12),
                automation.isRunning
                    ? FilledButton.tonalIcon(
                        onPressed: () => notifier.stop(),
                        icon: const Icon(Icons.stop),
                        label: const Text('Stop'),
                      )
                    : FilledButton.icon(
                        onPressed: () => _start(notifier),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Start'),
                      ),
              ],
            ),
          ),

          // Status bar
          if (automation.isRunning)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text('Step ${automation.stepCount}'),
                ],
              ),
            ),

          const Divider(),

          // Screenshot preview — prominent, with thinking overlay
          if (automation.latestScreenshot != null)
            Expanded(
              flex: 3,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(
                        Uint8List.fromList(automation.latestScreenshot!),
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                      ),
                      // "Thinking" overlay while AI processes
                      if (automation.isThinking)
                        Container(
                          color: Colors.black54,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.deepPurpleAccent,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'AI is analyzing this screen...',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      // Step badge
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Step ${automation.stepCount}',
                            style: const TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          if (automation.latestScreenshot != null)
            const SizedBox(height: 8),

          // Live log view
          Expanded(
            flex: 2,
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: automation.logs.length,
              itemBuilder: (context, index) {
                final log = automation.logs[automation.logs.length - 1 - index];
                return _LogTile(entry: log);
              },
            ),
          ),
        ],
      ),
    );
  }

  void _start(AutomationNotifier notifier) {
    final goal = _goalController.text.trim();
    if (goal.isNotEmpty) notifier.start(goal);
  }
}

class _LogTile extends StatelessWidget {
  final LogEntry entry;
  const _LogTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final color = switch (entry.level) {
      LogLevel.info => Colors.white70,
      LogLevel.action => Colors.lightBlueAccent,
      LogLevel.error => Colors.redAccent,
      LogLevel.success => Colors.greenAccent,
    };
    final icon = switch (entry.level) {
      LogLevel.info => Icons.info_outline,
      LogLevel.action => Icons.touch_app,
      LogLevel.error => Icons.error_outline,
      LogLevel.success => Icons.check_circle_outline,
    };

    final time =
        '${entry.timestamp.hour.toString().padLeft(2, '0')}:${entry.timestamp.minute.toString().padLeft(2, '0')}:${entry.timestamp.second.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(time, style: TextStyle(color: Colors.white38, fontSize: 12)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              entry.message,
              style: TextStyle(color: color, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
