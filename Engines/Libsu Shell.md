# Libsu Shell (Root Engine)

> Engine 5b — silent, unrestricted, requires root.

## How It Works

[libsu](https://github.com/topjohnwu/libsu) (by the Magisk author) provides a clean API for running shell commands as root. No accessibility service needed.

## Capabilities

| Action | Shell Command |
|--------|--------------|
| Tap | `input tap 300 500` |
| Swipe | `input swipe 200 800 200 300 300` |
| Type text | `input text "hello"` |
| Key event | `input keyevent 4` (back) |
| Screenshot | `screencap -p /sdcard/screen.png` |
| Launch app | `am start -n com.instagram.android/.activity.MainTabActivity` |

## Advantages Over Accessibility

- Faster execution
- Works on any screen, including system UI
- No user setup required (beyond granting root)
- Can interact with locked-down apps

## Code Sketch

```kotlin
import com.topjohnwu.superuser.Shell

fun tap(x: Int, y: Int) {
    Shell.cmd("input tap $x $y").exec()
}

fun screenshot(): ByteArray {
    Shell.cmd("screencap -p /sdcard/auto_screen.png").exec()
    return File("/sdcard/auto_screen.png").readBytes()
}

fun typeText(text: String) {
    Shell.cmd("input text '${text.replace(" ", "%s")}'").exec()
}
```

## Connects To

- **Up:** [[Native Controller]] (receives routed actions)
- **Down:** [[Target Apps]]

← Back to [[Architecture Overview]]

#engine #root #libsu #shell
