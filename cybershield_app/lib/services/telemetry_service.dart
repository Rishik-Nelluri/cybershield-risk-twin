// lib/services/telemetry_service.dart
import 'package:flutter/services.dart';

class TelemetryService {
  static const MethodChannel _channel = MethodChannel('com.cybershield/telemetry');

  static Future<Map<String, dynamic>> getLiveDeviceTelemetry() async {
    try {
      final Map<dynamic, dynamic>? result =
          await _channel.invokeMethod<Map<dynamic, dynamic>>('getDeviceTelemetry');

      if (result == null) return {};

      // Convert dynamic map to Map<String, dynamic>
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      print("Failed to get live telemetry: '${e.message}'.");
      return {};
    }
  }
}