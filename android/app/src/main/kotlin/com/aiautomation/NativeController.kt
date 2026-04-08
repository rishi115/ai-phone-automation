package com.aiautomation

import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Layer 4 — Native Controller.
 * Routes actions to the correct engine (root vs accessibility).
 */
class NativeController(
    private val context: Context,
    flutterEngine: FlutterEngine
) {
    companion object {
        private const val TAG = "NativeController"
    }

    private val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ai_automation")
    private val rootEngine = RootEngine()
    private val mainHandler = Handler(Looper.getMainLooper())

    init {
        channel.setMethodCallHandler { call, result ->
            Log.d(TAG, "Method called: ${call.method}")

            when (call.method) {
                "isRooted" -> {
                    val rooted = rootEngine.isRooted()
                    Log.d(TAG, "isRooted: $rooted")
                    result.success(rooted)
                }

                "isAccessibilityEnabled" -> {
                    val running = AccessibilityEngine.isRunning
                    Log.d(TAG, "isAccessibilityEnabled: $running, instance: ${AccessibilityEngine.instance}")
                    result.success(running)
                }

                "openAccessibilitySettings" -> {
                    val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    context.startActivity(intent)
                    result.success(true)
                }

                "performAction" -> {
                    try {
                        val args = call.arguments as Map<*, *>
                        val action = args["action"] as? String ?: ""
                        Log.d(TAG, "performAction: $action, args: $args")

                        // launch_app is handled directly — no engine routing needed
                        if (action == "launch_app") {
                            val packageName = args["package"] as? String ?: ""
                            Log.d(TAG, "launch_app: $packageName, rooted=${rootEngine.isRooted()}")
                            val launched = try {
                                if (rootEngine.isRooted()) {
                                    rootEngine.launchApp(packageName)
                                } else {
                                    launchPackage(packageName)
                                }
                            } catch (e: Exception) {
                                Log.e(TAG, "launch_app error for $packageName", e)
                                false
                            }
                            Log.d(TAG, "launch_app $packageName result: $launched")
                            result.success(launched)
                            return@setMethodCallHandler
                        }

                        val success = when {
                            rootEngine.isRooted() -> executeWithRoot(args)
                            AccessibilityEngine.isRunning -> executeWithAccessibility(args)
                            else -> {
                                Log.e(TAG, "No engine available")
                                result.error("NO_ENGINE", "No automation engine available.", null)
                                return@setMethodCallHandler
                            }
                        }
                        Log.d(TAG, "performAction result: $success")
                        result.success(success)
                    } catch (e: Exception) {
                        Log.e(TAG, "performAction error", e)
                        result.error("ACTION_FAILED", e.message, null)
                    }
                }

                "takeScreenshot" -> {
                    Log.d(TAG, "takeScreenshot called, rooted=${rootEngine.isRooted()}, a11y=${AccessibilityEngine.isRunning}")

                    try {
                        if (rootEngine.isRooted()) {
                            val bytes = rootEngine.takeScreenshot()
                            Log.d(TAG, "Root screenshot: ${bytes.size} bytes")
                            result.success(bytes)
                        } else if (AccessibilityEngine.isRunning) {
                            Log.d(TAG, "Taking accessibility screenshot...")

                            // Safety timeout — if callback never fires, don't hang
                            var responded = false
                            val timeoutRunnable = Runnable {
                                if (!responded) {
                                    responded = true
                                    Log.e(TAG, "Screenshot timed out after 8s")
                                    result.error("SCREENSHOT_TIMEOUT", "Screenshot timed out", null)
                                }
                            }
                            mainHandler.postDelayed(timeoutRunnable, 8000)

                            AccessibilityEngine.takeScreenshot { bytes ->
                                mainHandler.removeCallbacks(timeoutRunnable)
                                if (!responded) {
                                    responded = true
                                    if (bytes != null) {
                                        Log.d(TAG, "A11y screenshot: ${bytes.size} bytes")
                                        result.success(bytes)
                                    } else {
                                        Log.e(TAG, "A11y screenshot returned null")
                                        result.error("SCREENSHOT_FAILED", "Screenshot returned null", null)
                                    }
                                }
                            }
                        } else {
                            Log.e(TAG, "No engine for screenshot")
                            result.error("NO_ENGINE", "No engine available for screenshot", null)
                        }
                    } catch (e: Exception) {
                        Log.e(TAG, "takeScreenshot error", e)
                        result.error("SCREENSHOT_FAILED", e.message, null)
                    }
                }

                "getUiTree" -> {
                    val tree = AccessibilityEngine.getUiTreeJson()
                    Log.d(TAG, "getUiTree: ${tree?.length ?: 0} chars")
                    result.success(tree)
                }

                "minimizeApp" -> {
                    Log.d(TAG, "minimizeApp called")
                    val intent = Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_HOME)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    context.startActivity(intent)
                    result.success(true)
                }

                "launchApp" -> {
                    try {
                        val packageName = call.arguments as? String ?: ""
                        Log.d(TAG, "launchApp: $packageName")
                        val launched = if (rootEngine.isRooted()) {
                            rootEngine.launchApp(packageName)
                        } else {
                            val launchIntent = context.packageManager.getLaunchIntentForPackage(packageName)
                            if (launchIntent != null) {
                                launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                context.startActivity(launchIntent)
                                true
                            } else {
                                false
                            }
                        }
                        result.success(launched)
                    } catch (e: Exception) {
                        Log.e(TAG, "launchApp error", e)
                        result.error("LAUNCH_FAILED", e.message, null)
                    }
                }

                "getInstalledApps" -> {
                    try {
                        val pm = context.packageManager
                        val intent = Intent(Intent.ACTION_MAIN).apply {
                            addCategory(Intent.CATEGORY_LAUNCHER)
                        }
                        val apps = pm.queryIntentActivities(intent, 0)
                        val jsonArray = org.json.JSONArray()
                        for (app in apps) {
                            val obj = org.json.JSONObject()
                            obj.put("name", app.loadLabel(pm).toString())
                            obj.put("package", app.activityInfo.packageName)
                            jsonArray.put(obj)
                        }
                        result.success(jsonArray.toString())
                    } catch (e: Exception) {
                        Log.e(TAG, "getInstalledApps error", e)
                        result.error("APPS_FAILED", e.message, null)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun executeWithRoot(args: Map<*, *>): Boolean {
        return when (args["action"] as? String) {
            "tap" -> {
                val x = (args["x"] as Number).toInt()
                val y = (args["y"] as Number).toInt()
                rootEngine.tap(x, y)
            }
            "swipe" -> {
                rootEngine.swipe(
                    (args["startX"] as Number).toInt(), (args["startY"] as Number).toInt(),
                    (args["endX"] as Number).toInt(), (args["endY"] as Number).toInt()
                )
            }
            "type" -> rootEngine.typeText(args["text"] as String)
            "back" -> rootEngine.pressBack()
            "home" -> rootEngine.pressHome()
            else -> false
        }
    }

    private fun executeWithAccessibility(args: Map<*, *>): Boolean {
        return when (args["action"] as? String) {
            "tap" -> {
                val x = (args["x"] as Number).toFloat()
                val y = (args["y"] as Number).toFloat()
                AccessibilityEngine.tap(x, y)
            }
            "swipe" -> {
                AccessibilityEngine.swipe(
                    (args["startX"] as Number).toFloat(), (args["startY"] as Number).toFloat(),
                    (args["endX"] as Number).toFloat(), (args["endY"] as Number).toFloat()
                )
            }
            "type" -> AccessibilityEngine.typeText(args["text"] as String)
            "back" -> AccessibilityEngine.pressBack()
            "home" -> AccessibilityEngine.pressHome()
            else -> false
        }
    }

    /**
     * Tries 3 strategies to launch an app by package name.
     * Handles system apps and split APKs (e.g. YouTube on Samsung).
     */
    private fun launchPackage(packageName: String): Boolean {
        val pm = context.packageManager

        // Strategy 1: standard getLaunchIntentForPackage
        pm.getLaunchIntentForPackage(packageName)?.let {
            it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(it)
            Log.d(TAG, "launchPackage [$packageName] via getLaunchIntentForPackage")
            return true
        }

        // Strategy 2: query CATEGORY_LAUNCHER activities for the package
        val queryIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
            setPackage(packageName)
        }
        val activities = pm.queryIntentActivities(queryIntent, 0)
        if (activities.isNotEmpty()) {
            val ai = activities[0].activityInfo
            val intent = Intent(Intent.ACTION_MAIN).apply {
                setClassName(ai.packageName, ai.name)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            Log.d(TAG, "launchPackage [$packageName] via queryIntentActivities → ${ai.name}")
            return true
        }

        // Strategy 3: get package info with GET_ACTIVITIES and find the first LAUNCHER activity
        try {
            @Suppress("DEPRECATION")
            val pkgInfo = pm.getPackageInfo(packageName, android.content.pm.PackageManager.GET_ACTIVITIES)
            pkgInfo.activities?.firstOrNull()?.let { ai ->
                val intent = Intent(Intent.ACTION_MAIN).apply {
                    setClassName(packageName, ai.name)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(intent)
                Log.d(TAG, "launchPackage [$packageName] via GET_ACTIVITIES → ${ai.name}")
                return true
            }
        } catch (e: Exception) {
            Log.e(TAG, "launchPackage GET_ACTIVITIES failed for $packageName", e)
        }

        Log.e(TAG, "launchPackage: all strategies failed for $packageName")
        return false
    }
}
