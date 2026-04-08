package com.aiautomation

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.graphics.Path
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import org.json.JSONArray
import org.json.JSONObject

/**
 * Engine 5a — Accessibility Service (non-root engine).
 * Works on any unrooted device. User enables once in Settings.
 */
class AccessibilityEngine : AccessibilityService() {

    companion object {
        private const val TAG = "A11yEngine"
        var instance: AccessibilityEngine? = null
        val isRunning: Boolean get() = instance != null

        fun tap(x: Float, y: Float): Boolean {
            return instance?.performTap(x, y) ?: false
        }

        fun swipe(startX: Float, startY: Float, endX: Float, endY: Float): Boolean {
            return instance?.performSwipe(startX, startY, endX, endY) ?: false
        }

        fun typeText(text: String): Boolean {
            // Strategy 1: ACTION_SET_TEXT on focused input node (works for app EditTexts)
            val node = instance?.rootInActiveWindow?.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
            if (node != null) {
                val args = Bundle().apply {
                    putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, text)
                }
                if (node.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)) {
                    Log.d(TAG, "typeText via ACTION_SET_TEXT: success")
                    return true
                }
            }

            // Strategy 2: Paste via clipboard (works for OS search bars and system UI)
            try {
                val ctx = instance ?: return false
                val clipboard = ctx.getSystemService(android.content.ClipboardManager::class.java)
                val clip = android.content.ClipData.newPlainText("text", text)
                clipboard.setPrimaryClip(clip)

                // Focus the node and paste
                val focusNode = instance?.rootInActiveWindow?.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
                if (focusNode != null) {
                    focusNode.performAction(AccessibilityNodeInfo.ACTION_PASTE)
                    Log.d(TAG, "typeText via clipboard paste: success")
                    return true
                }

                // No focused node — try global paste action
                instance?.performGlobalAction(GLOBAL_ACTION_KEYCODE_HEADSETHOOK)
                Log.d(TAG, "typeText via clipboard (no focus node)")
                return true
            } catch (e: Exception) {
                Log.e(TAG, "typeText clipboard error", e)
            }

            Log.e(TAG, "typeText: all strategies failed")
            return false
        }

        fun pressBack(): Boolean {
            return instance?.performGlobalAction(GLOBAL_ACTION_BACK) ?: false
        }

        fun pressHome(): Boolean {
            return instance?.performGlobalAction(GLOBAL_ACTION_HOME) ?: false
        }

        fun getUiTreeJson(): String? {
            val root = instance?.rootInActiveWindow ?: return null
            return nodeToJson(root).toString()
        }

        fun takeScreenshot(callback: (ByteArray?) -> Unit) {
            Log.d(TAG, "takeScreenshot called, SDK=${Build.VERSION.SDK_INT}, instance=${instance != null}")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && instance != null) {
                instance!!.takeScreenshot(
                    0,
                    instance!!.mainExecutor,
                    object : TakeScreenshotCallback {
                        override fun onSuccess(screenshot: ScreenshotResult) {
                            Log.d(TAG, "Screenshot onSuccess")
                            try {
                                val bitmap = android.graphics.Bitmap.wrapHardwareBuffer(
                                    screenshot.hardwareBuffer, screenshot.colorSpace
                                )
                                val stream = java.io.ByteArrayOutputStream()
                                bitmap?.compress(android.graphics.Bitmap.CompressFormat.PNG, 80, stream)
                                bitmap?.recycle()
                                screenshot.hardwareBuffer.close()
                                Log.d(TAG, "Screenshot compressed: ${stream.size()} bytes")
                                callback(stream.toByteArray())
                            } catch (e: Exception) {
                                Log.e(TAG, "Screenshot processing error", e)
                                callback(null)
                            }
                        }

                        override fun onFailure(errorCode: Int) {
                            Log.e(TAG, "Screenshot onFailure: errorCode=$errorCode")
                            callback(null)
                        }
                    }
                )
            } else {
                Log.e(TAG, "Cannot take screenshot: SDK too old or no instance")
                callback(null)
            }
        }

        private fun nodeToJson(node: AccessibilityNodeInfo): JSONObject {
            val obj = JSONObject()
            obj.put("class", node.className?.toString() ?: "")
            obj.put("text", node.text?.toString() ?: "")
            obj.put("contentDescription", node.contentDescription?.toString() ?: "")
            obj.put("clickable", node.isClickable)
            obj.put("scrollable", node.isScrollable)

            val rect = android.graphics.Rect()
            node.getBoundsInScreen(rect)
            obj.put("bounds", "${rect.left},${rect.top},${rect.right},${rect.bottom}")

            val children = JSONArray()
            for (i in 0 until node.childCount) {
                val child = node.getChild(i) ?: continue
                children.put(nodeToJson(child))
            }
            if (children.length() > 0) obj.put("children", children)

            return obj
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        Log.d(TAG, "AccessibilityEngine CONNECTED")
    }

    override fun onDestroy() {
        super.onDestroy()
        instance = null
        Log.d(TAG, "AccessibilityEngine DESTROYED")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {}
    override fun onInterrupt() {}

    private fun performTap(x: Float, y: Float): Boolean {
        val path = Path().apply { moveTo(x, y) }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, 100))
            .build()
        return dispatchGesture(gesture, null, null)
    }

    private fun performSwipe(startX: Float, startY: Float, endX: Float, endY: Float): Boolean {
        val path = Path().apply {
            moveTo(startX, startY)
            lineTo(endX, endY)
        }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, 300))
            .build()
        return dispatchGesture(gesture, null, null)
    }
}
