# AI Phone Automation

An Android app that lets you type a natural language goal and have AI autonomously control your phone to complete it.

> "Open CometChat and send a message to John" → AI navigates, finds the app, opens it, and sends the message.

## How it works

```
User Goal → Flutter UI → AI Brain → Method Channel → Native Controller → Device
                                                                              ↑
                                                              screenshot feedback loop
```

1. You type a goal
2. The app minimizes and takes a screenshot
3. AI (Mistral Small via NVIDIA API) analyzes the screen and decides the next action
4. Action is executed on the device (tap, swipe, type, etc.)
5. New screenshot → repeat until goal is complete

## Features

- Works on **rooted** and **non-rooted** devices
- Non-root: uses Android Accessibility Service
- Root: uses libsu shell commands (faster, unrestricted)
- Smart loading detection — waits for screens to fully load before acting
- App drawer navigation to find any installed app

## Setup

### 1. Get a NVIDIA API key

Sign up at [integrate.api.nvidia.com](https://integrate.api.nvidia.com) and create an API key.

### 2. Configure environment

```bash
cp .env.example .env
# Edit .env and add your NVIDIA_API_KEY
```

### 3. Enable Accessibility Service (non-root)

1. Build and install the app
2. Go to Settings → Accessibility → Installed Services
3. Enable "AI Phone Automation"

### 4. Run

```bash
flutter pub get
flutter run
```

## Tech Stack

- **Flutter** + Riverpod (UI & state)
- **Kotlin** (Android native — Accessibility Service + libsu)
- **NVIDIA API** — Mistral Small 4 (119B) with reasoning
- **Method Channel** — Dart ↔ Kotlin bridge

## Architecture

| Layer | File | Role |
|-------|------|------|
| UI | `lib/screens/home_screen.dart` | Goal input, live logs |
| AI Brain | `lib/services/ai_brain.dart` | NVIDIA API, action parsing |
| Bridge | `lib/services/platform_bridge.dart` | Dart ↔ Kotlin |
| Controller | `NativeController.kt` | Routes to engine |
| Non-root engine | `AccessibilityEngine.kt` | Gestures via A11y |
| Root engine | `RootEngine.kt` | Shell commands via libsu |

## Requirements

- Android 8.0+ (API 26+)
- Flutter 3.16+
- NVIDIA API key

## License

MIT
