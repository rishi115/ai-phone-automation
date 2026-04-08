# Architecture Overview

> Each layer does one job. Tap any link to learn more.

## Layer Stack (top → bottom)

| # | Layer | Role |
|---|-------|------|
| 1 | [[Flutter UI]] | User types a goal, sees live AI logs |
| 2 | [[AI Brain]] | Screenshot + UI tree → Claude API → action command |
| 3 | [[Method Channel]] | Dart ↔ Kotlin bridge |
| 4 | [[Native Controller]] | Root check, routes to correct engine |
| 5a | [[Accessibility Service]] | Non-root path (user enables once) |
| 5b | [[Libsu Shell]] | Rooted path (silent, unrestricted) |
| 6 | [[Target Apps]] | Any app on device |

## Flow

```
User Goal
    ↓
┌─────────────┐
│ Flutter UI   │  ← user input + live logs
└──────┬──────┘
       ↓
┌─────────────┐
│  AI Brain    │  ← screenshot + UI tree → Claude API
└──────┬──────┘
       ↓
       │  {"action": "tap", "x": 300, "y": 500}
       ↓
┌─────────────┐
│Method Channel│  ← Dart ↔ Kotlin
└──────┬──────┘
       ↓
┌──────────────────┐
│ Native Controller │  ← root check
└──┬───────────┬───┘
   ↓           ↓
┌────────┐ ┌────────┐
│ A11y   │ │ libsu  │
│Service │ │ Shell  │
└───┬────┘ └───┬────┘
    ↓          ↓
┌──────────────────┐
│   Target App     │  ← Instagram, WhatsApp, etc.
└──────────────────┘
       ↓
  screenshot ──→ back to AI Brain  ← [[Feedback Loop]]
```

## Key Concepts

- [[Feedback Loop]] — after every action, a fresh screenshot goes back to the AI
- [[Target Apps]] — any installed app on the device

## Tags

#architecture #flutter #android #ai-automation
