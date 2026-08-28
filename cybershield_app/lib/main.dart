// lib/main.dart
import 'package:flutter/material.dart';
import 'models/risk_assessment.dart';
import 'services/api_service.dart';
import 'services/telemetry_service.dart';

void main() {
  runApp(const CyberShieldApp());
}

class CyberShieldApp extends StatelessWidget {
  const CyberShieldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CyberShield',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF38BDF8),
          surface: Color(0xFF1E293B),
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = false;
  RiskAssessment? _assessment;
  String? _errorMessage;

  Future<void> _runAssessment() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final liveTelemetry = await TelemetryService.getLiveDeviceTelemetry();

      final telemetryPayload = {
        "is_rooted": liveTelemetry["is_rooted"] ?? false,
        "screen_lock_enabled": liveTelemetry["screen_lock_enabled"] ?? true,
        "developer_options_enabled": liveTelemetry["developer_options_enabled"] ?? false,
        "dangerous_permissions_count": liveTelemetry["dangerous_permissions_count"] ?? 0,
        "wifi_security_type": liveTelemetry["wifi_security_type"] ?? "WPA2",
        "is_vpn_active": false,
        "two_factor_enabled": false,
        "uses_reused_passwords": true,
      };

      final result = await ApiService.assessRisk(telemetryPayload);

      setState(() {
        _assessment = result;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Color _getRiskColor(double score) {
    if (score < 30) return Colors.greenAccent;
    if (score < 65) return Colors.amberAccent;
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CyberShield - Risk Twin'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Digital Twin Security Posture',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              'Continuous vulnerability analysis & simulation',
              style: TextStyle(fontSize: 13, color: Colors.white60),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            if (_assessment != null) ...[
              _buildScoreCard(_assessment!),
              const SizedBox(height: 24),
              _buildSimulationSection(_assessment!.scenarios),
            ],

            if (_assessment == null && !_isLoading && _errorMessage == null)
              _buildPlaceholderCard(),

            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.redAccent),
                ),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.redAccent),
                  textAlign: TextAlign.center,
                ),
              ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: _isLoading ? null : _runAssessment,
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.security),
              label: Text(
                _isLoading ? 'Auditing Telemetry...' : 'Run Security Assessment',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderCard() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: const [
          Icon(Icons.shield_outlined, size: 70, color: Colors.white30),
          SizedBox(height: 16),
          Text('No Assessment Data', style: TextStyle(fontSize: 16, color: Colors.white70)),
          SizedBox(height: 6),
          Text('Tap below to scan your posture.', style: TextStyle(fontSize: 12, color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _buildScoreCard(RiskAssessment assessment) {
    final riskColor = _getRiskColor(assessment.riskScore);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: riskColor.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Text(
            '${assessment.riskScore.toStringAsFixed(1)} / 100',
            style: TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.bold,
              color: riskColor,
            ),
          ),
          Text(
            'RISK LEVEL: ${assessment.riskLevel}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: riskColor,
              letterSpacing: 1.2,
            ),
          ),
          const Divider(height: 32, color: Colors.white10),
          _buildMetricRow('Device Security', '${assessment.breakdown.device}%'),
          _buildMetricRow('Permission Exposure', '${assessment.breakdown.permissions}%'),
          _buildMetricRow('Network Exposure', '${assessment.breakdown.network}%'),
          _buildMetricRow('Account Hygiene', '${assessment.breakdown.hygiene}%'),
          if (assessment.compoundPenalty > 0)
            _buildMetricRow('Compound Multiplier', '+${assessment.compoundPenalty} pts', isWarning: true),
        ],
      ),
    );
  }

  Widget _buildSimulationSection(List<AttackScenario> scenarios) {
    if (scenarios.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'No critical exploit paths detected for current posture.',
          style: TextStyle(color: Colors.greenAccent),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Awareness Attack Simulations',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 12),
        ...scenarios.map((scenario) => _buildScenarioCard(scenario)).toList(),
      ],
    );
  }

  Widget _buildScenarioCard(AttackScenario scenario) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amberAccent.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  scenario.title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.amberAccent),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  scenario.severity,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Exploit Chain Path:', style: TextStyle(fontSize: 12, color: Colors.white60)),
          const SizedBox(height: 6),
          ...scenario.chain.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final step = entry.value;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$idx. ', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                  Expanded(child: Text(step, style: const TextStyle(color: Colors.white70, fontSize: 12))),
                ],
              ),
            );
          }),
          const Divider(height: 20, color: Colors.white10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.check_circle_outline, size: 16, color: Colors.greenAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mitigation: ${scenario.mitigation}',
                  style: const TextStyle(fontSize: 12, color: Colors.greenAccent),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String title, String value, {bool isWarning = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 14)),
          Text(
            value,
            style: TextStyle(
              color: isWarning ? Colors.orangeAccent : Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}