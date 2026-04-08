import 'dart:typed_data';
import 'package:flutter/services.dart';
import '../models/action_model.dart';

/// Layer 3 — Method Channel bridge to native Kotlin.
class PlatformBridge {
  static const _channel = MethodChannel('ai_automation');

  /// Check if the device is rooted.
  Future<bool> isRooted() async {
    final result = await _channel.invokeMethod<bool>('isRooted');
    return result ?? false;
  }

  /// Check if the accessibility service is enabled.
  Future<bool> isAccessibilityEnabled() async {
    final result = await _channel.invokeMethod<bool>('isAccessibilityEnabled');
    return result ?? false;
  }

  /// Open accessibility settings so user can enable the service.
  Future<void> openAccessibilitySettings() async {
    await _channel.invokeMethod('openAccessibilitySettings');
  }

  /// Execute an action on the device.
  Future<bool> performAction(AutomationAction action) async {
    final result = await _channel.invokeMethod<bool>(
      'performAction',
      action.toJson(),
    );
    return result ?? false;
  }

  /// Minimize the app (go to home screen).
  Future<void> minimizeApp() async {
    await _channel.invokeMethod('minimizeApp');
  }

  /// Capture a screenshot of the current screen.
  Future<Uint8List> takeScreenshot() async {
    final result = await _channel.invokeMethod<Uint8List>('takeScreenshot');
    if (result == null) throw Exception('Failed to capture screenshot');
    return result;
  }

  /// Get the UI accessibility tree as JSON string.
  Future<String?> getUiTree() async {
    return await _channel.invokeMethod<String>('getUiTree');
  }

  /// Get list of installed apps as JSON: [{"name": "Instagram", "package": "com.instagram.android"}, ...]
  Future<String?> getInstalledApps() async {
    return await _channel.invokeMethod<String>('getInstalledApps');
  }
}
