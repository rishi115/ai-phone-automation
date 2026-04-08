# Method Channel

> Layer 3 — the Dart ↔ Kotlin bridge.

## Responsibility

- Serialize action commands from Dart and send to native Kotlin
- Return results (screenshot bytes, success/failure) back to Dart

## How It Works

Flutter's `MethodChannel` lets Dart call platform-specific code:

```dart
// Dart side
final channel = MethodChannel('ai_automation');

// Send action
final result = await channel.invokeMethod('performAction', {
  'action': 'tap',
  'x': 300,
  'y': 500,
});

// Get screenshot
final Uint8List screenshot = await channel.invokeMethod('takeScreenshot');
```

```kotlin
// Kotlin side
channel.setMethodCallHandler { call, result ->
    when (call.method) {
        "performAction" -> {
            val action = call.argument<String>("action")
            // route to engine...
            result.success(true)
        }
        "takeScreenshot" -> {
            val bytes = captureScreen()
            result.success(bytes)
        }
    }
}
```

## Connects To

- **Up:** [[AI Brain]] (receives action commands)
- **Down:** [[Native Controller]] (forwards to platform code)

← Back to [[Architecture Overview]]

#layer #flutter #kotlin #platform-channel
