# Flutter UI

> Layer 1 — the user-facing surface.

## Responsibility

- Accept a natural-language goal from the user (e.g. "open Instagram and like the first 3 posts")
- Display live logs of what the AI is doing in real time
- Show screenshot previews of each step

## Tech

- **Framework:** Flutter (Dart)
- **State:** Provider or Riverpod
- **Connects to:** [[AI Brain]] (sends goal, receives status updates)

## Key Widgets

| Widget | Purpose |
|--------|---------|
| `GoalInput` | Text field for user's automation goal |
| `LiveLogView` | Scrolling log of AI actions |
| `ScreenshotPreview` | Current device screenshot thumbnail |
| `StatusIndicator` | Running / paused / done |

## Data Flow

```
GoalInput → AI Brain → LiveLogView (stream updates)
                     → ScreenshotPreview (each step)
```

← Back to [[Architecture Overview]]

#layer #flutter #ui
