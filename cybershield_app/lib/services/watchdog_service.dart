// lib/services/watchdog_service.dart
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WatchdogService {
  static const MethodChannel _channel = MethodChannel('com.cybershield/telemetry');
  static const String _prefKey = 'watchdog_enabled';

  static Future<void> initializeWatchdog() async {
    final enabled = await isWatchdogEnabled();
    await setWatchdogEnabled(enabled);
  }

  static Future<void> setWatchdogEnabled(bool enable) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, enable);
    try {
      await _channel.invokeMethod('setWatchdogEnabled', {'enabled': enable});
    } catch (_) {}
  }

  static Future<void> triggerTestWatchdog() async {
    try {
      await _channel.invokeMethod('triggerImmediateWatchdog');
    } catch (_) {}
  }

  static Future<bool> isWatchdogEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKey) ?? true;
  }
}