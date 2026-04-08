# AI Brain

> Layer 2 — the decision maker.

## Responsibility

- Receive a screenshot (PNG) + UI accessibility tree (JSON)
- Send both to Claude API with the user's goal as context
- Parse the response into a structured action command

## Input → Output

```
Input:
  - screenshot: base64 PNG
  - ui_tree: JSON accessibility node tree
  - goal: "like the first 3 posts on Instagram"
  - history: previous actions taken

Output:
  {"action": "tap", "x": 300, "y": 500}
  {"action": "swipe", "startX": 200, "startY": 800, "endX": 200, "endY": 300}
  {"action": "type", "text": "hello world"}
  {"action": "done", "summary": "Liked 3 posts"}
```

## Claude API Integration

- Model: `claude-sonnet` or `claude-opus` (vision-capable)
- System prompt defines the action schema
- Conversation history maintains context across steps
- Temperature: low (0.1) for deterministic actions

## Connects To

- **Up:** [[Flutter UI]] (receives goal, sends logs)
- **Down:** [[Method Channel]] (sends action commands)
- **Loop:** [[Feedback Loop]] (receives fresh screenshot after each action)

← Back to [[Architecture Overview]]

#layer #ai #claude #vision
