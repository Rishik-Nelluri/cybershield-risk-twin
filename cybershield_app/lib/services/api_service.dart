// lib/services/api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/risk_assessment.dart';

class ApiService {
  // IMPORTANT: For physical Android devices via USB, 
  // 'localhost' or '127.0.0.1' points to the phone itself, NOT your PC!
  // We use your PC's local Wi-Fi IP address (e.g., http://192.168.x.x:5000)
  // or use ADB reverse port forwarding.
  static const String baseUrl = 'http://127.0.0.1:5000/api/v1';

  static Future<RiskAssessment> assessRisk(Map<String, dynamic> telemetryData) async {
    final url = Uri.parse('$baseUrl/assess');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(telemetryData),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = jsonDecode(response.body);
        return RiskAssessment.fromJson(body['data']);
      } else {
        throw Exception('Server returned status code: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to connect to CyberShield Engine: $e');
    }
  }
}