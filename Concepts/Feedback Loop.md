# Feedback Loop

> The dashed arrow on the right side of the diagram.

## How It Works

After every action the AI takes, a fresh screenshot is captured and sent back to the [[AI Brain]]. This creates a closed loop:

```
AI Brain → action → Engine → Target App
                                  ↓
                            screenshot
                                  ↓
                          AI Brain (next step)
```

## Loop Steps

1. **AI Brain** decides an action (e.g. tap at x:300, y:500)
2. Action is sent through [[Method Channel]] → [[Native Controller]] → Engine
3. Engine executes on [[Target Apps]]
4. Short delay (300-500ms) for UI to settle
5. Fresh screenshot captured
6. Screenshot + updated UI tree sent back to [[AI Brain]]
7. AI evaluates: goal complete? → done. Otherwise → step 1.

## Termination Conditions

- AI returns `{"action": "done"}` — goal achieved
- Max step limit reached (safety cap, e.g. 50 steps)
- User manually stops from [[Flutter UI]]
- Error threshold exceeded (3 consecutive failures)

## Why This Matters

Without the feedback loop, the AI would be "blind" — it wouldn't know if a tap actually worked, if a page loaded, or if an error dialog appeared. The loop makes it adaptive and self-correcting.

← Back to [[Architecture Overview]]

#concept #loop #core-mechanic
