// lib/services/telemetry_service.dart
import 'package:flutter/services.dart';

class TelemetryService {
  static const MethodChannel _channel = MethodChannel('com.cybershield/telemetry');

  static Future<Map<String, dynamic>> getLiveDeviceTelemetry() async {
    try {
      final Map<dynamic, dynamic>? result = await _channel.invokeMethod('getDeviceTelemetry');
      if (result != null) {
        return Map<String, dynamic>.from(result);
      }
    } on PlatformException catch (e) {
      print("Failed to get live telemetry: '${e.message}'.");
    }
    return {};
  }

  static Future<void> openSystemSetting(String settingType, {String? packageName}) async {
    try {
      await _channel.invokeMethod('openSystemSetting', {
        'type': settingType,
        'packageName': packageName,
      });
    } on PlatformException catch (e) {
      print("Failed to open setting: '${e.message}'.");
    }
  }
}