# Native Controller

> Layer 4 — the router and gatekeeper.

## Responsibility

- Check if device is rooted
- Route actions to the appropriate engine:
  - **Rooted** → [[Libsu Shell]]
  - **Non-root** → [[Accessibility Service]]

## Root Detection

```kotlin
fun isRooted(): Boolean {
    return try {
        val process = Runtime.getRuntime().exec("su")
        process.outputStream.close()
        process.waitFor() == 0
    } catch (e: Exception) {
        false
    }
}
```

## Routing Logic

```kotlin
fun execute(action: Action) {
    if (isRooted()) {
        libsuEngine.execute(action)
    } else {
        accessibilityEngine.execute(action)
    }
}
```

## Connects To

- **Up:** [[Method Channel]]
- **Down:** [[Accessibility Service]] or [[Libsu Shell]]

← Back to [[Architecture Overview]]

#layer #kotlin #android #native
