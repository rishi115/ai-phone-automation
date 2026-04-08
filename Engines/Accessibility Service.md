# Accessibility Service (Non-Root Engine)

> Engine 5a — works on any unrooted device.

## How It Works

Android's `AccessibilityService` API lets an app:
- Read the UI tree of any foreground app
- Perform gestures (tap, swipe, type)
- No root required — user enables it once in Settings → Accessibility

## Setup

User enables the service once:
`Settings → Accessibility → AI Automation → Enable`

## Capabilities

| Action | Method |
|--------|--------|
| Tap | `GestureDescription` with single point |
| Swipe | `GestureDescription` with path |
| Type text | `Bundle` with `ACTION_SET_TEXT` |
| Read UI | `getRootInActiveWindow()` |
| Screenshot | `takeScreenshot()` (API 30+) |

## Limitations

- Slightly slower than root commands
- Some system dialogs may block interaction
- Screenshot API requires Android 11+

## Code Sketch

```kotlin
class AutomationService : AccessibilityService() {

    fun tap(x: Float, y: Float) {
        val path = Path().apply { moveTo(x, y) }
        val gesture = GestureDescription.Builder()
            .addStroke(StrokeDescription(path, 0, 100))
            .build()
        dispatchGesture(gesture, null, null)
    }

    fun getUiTree(): AccessibilityNodeInfo? {
        return rootInActiveWindow
    }
}
```

## Connects To

- **Up:** [[Native Controller]] (receives routed actions)
- **Down:** [[Target Apps]]

← Back to [[Architecture Overview]]

#engine #accessibility #non-root #android
