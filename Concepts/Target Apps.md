# Target Apps

> Layer 6 — the destination. Any app on the device.

## What Counts as a Target

Literally any installed app:
- Instagram, WhatsApp, Twitter/X, TikTok
- Settings, Phone, Camera
- Chrome, Gmail, Maps
- Banking apps, games, anything

## Why Any App Works

Both engines operate at the OS level, not the app level:
- [[Accessibility Service]] reads the system-wide UI tree
- [[Libsu Shell]] sends input events to the OS input subsystem

The target app has no idea it's being automated. From its perspective, a real human is tapping the screen.

## Launching Apps

```kotlin
// By package name
Shell.cmd("am start -n com.instagram.android/.activity.MainTabActivity").exec()

// By intent
Shell.cmd("am start -a android.intent.action.VIEW -d 'https://instagram.com'").exec()
```

← Back to [[Architecture Overview]]

#concept #target #apps
