# Abstraction Diagram

> Visual representation of the full architecture.

```
╔══════════════════════════════════════════════════════════════╗
║                                                              ║
║   ┌──────────────────────────────────────┐                   ║
║   │          🎯 FLUTTER UI               │                   ║
║   │  User types goal, sees live AI logs  │                   ║
║   └──────────────────┬───────────────────┘                   ║
║                      │                                       ║
║                      ▼                                       ║
║   ┌──────────────────────────────────────┐      ┌────────┐  ║
║   │          🧠 AI BRAIN                 │◄─────│FEEDBACK│  ║
║   │  Screenshot + UI tree → Claude API   │      │  LOOP  │  ║
║   │  → {"action":"tap","x":300,"y":500}  │      │        │  ║
║   └──────────────────┬───────────────────┘      │   ↑    │  ║
║                      │                           │   │    │  ║
║                      ▼                           │   │    │  ║
║   ┌──────────────────────────────────────┐      │   │    │  ║
║   │        🔌 METHOD CHANNEL             │      │   │    │  ║
║   │        Dart ↔ Kotlin bridge          │      │   │    │  ║
║   └──────────────────┬───────────────────┘      │   │    │  ║
║                      │                           │   │    │  ║
║                      ▼                           │   │    │  ║
║   ┌──────────────────────────────────────┐      │   │    │  ║
║   │       🛡️ NATIVE CONTROLLER           │      │   │    │  ║
║   │    Root check → route to engine      │      │   │    │  ║
║   └────────┬─────────────────┬───────────┘      │   │    │  ║
║            │                 │                   │   │    │  ║
║     non-root            rooted                   │   │    │  ║
║            ▼                 ▼                   │   │    │  ║
║   ┌────────────────┐ ┌────────────────┐         │   │    │  ║
║   │ ♿ ACCESSIBILITY│ │ 🔓 LIBSU SHELL │         │   │    │  ║
║   │    SERVICE     │ │   (root cmds)  │         │   │    │  ║
║   │ (user enables  │ │  (silent,      │         │   │    │  ║
║   │  once)         │ │  unrestricted) │         │   │    │  ║
║   └───────┬────────┘ └───────┬────────┘         │   │    │  ║
║           │                  │                   │   │    │  ║
║           └────────┬─────────┘                   │   │    │  ║
║                    ▼                             │   │    │  ║
║   ┌──────────────────────────────────────┐      │   │    │  ║
║   │        📱 TARGET APP                 │──────┘   │    │  ║
║   │  Instagram, WhatsApp, Settings, etc. │ screenshot    │  ║
║   └──────────────────────────────────────┘          │    │  ║
║                                                     └────┘  ║
╚══════════════════════════════════════════════════════════════╝
```

## Legend

| Symbol | Meaning |
|--------|---------|
| 🎯 | User-facing layer |
| 🧠 | AI decision layer |
| 🔌 | Platform bridge |
| 🛡️ | Gatekeeper / router |
| ♿ | Accessibility-based engine |
| 🔓 | Root-based engine |
| 📱 | Any target application |
| ← ─ ─ | Feedback loop (screenshot back to AI) |

## Notes

- The feedback loop is what makes this **autonomous** rather than scripted
- Both engine paths converge on the same target — the app doesn't know which path was used
- See [[Feedback Loop]] for termination conditions

← Back to [[Architecture Overview]]

#diagram #visual #architecture
