package com.aiautomation

import com.topjohnwu.superuser.Shell
import java.io.File

/**
 * Engine 5b — Libsu Shell (root engine).
 * Silent, unrestricted, requires root.
 */
class RootEngine {

    fun isRooted(): Boolean {
        return try {
            Shell.isAppGrantedRoot() == true
        } catch (e: Exception) {
            false
        }
    }

    fun tap(x: Int, y: Int): Boolean {
        val result = Shell.cmd("input tap $x $y").exec()
        return result.isSuccess
    }

    fun swipe(startX: Int, startY: Int, endX: Int, endY: Int, durationMs: Int = 300): Boolean {
        val result = Shell.cmd("input swipe $startX $startY $endX $endY $durationMs").exec()
        return result.isSuccess
    }

    fun typeText(text: String): Boolean {
        // Use clipboard approach for root too — more reliable than input text for special chars
        val escaped = text
            .replace("\\", "\\\\")
            .replace("\"", "\\\"")
            .replace("'", "\\'")
            .replace(" ", "%s")
            .replace("&", "\\&")
        val result = Shell.cmd("input text '$escaped'").exec()
        return result.isSuccess
    }

    fun pressBack(): Boolean {
        val result = Shell.cmd("input keyevent 4").exec()
        return result.isSuccess
    }

    fun pressHome(): Boolean {
        val result = Shell.cmd("input keyevent 3").exec()
        return result.isSuccess
    }

    fun takeScreenshot(): ByteArray {
        val path = "/sdcard/ai_auto_screen.png"
        Shell.cmd("screencap -p $path").exec()
        val file = File(path)
        val bytes = file.readBytes()
        file.delete()
        return bytes
    }

    fun launchApp(packageName: String): Boolean {
        val result = Shell.cmd(
            "monkey -p $packageName -c android.intent.category.LAUNCHER 1"
        ).exec()
        return result.isSuccess
    }
}
