// lib/screens/app_audit_screen.dart
import 'package:flutter/material.dart';
import '../services/telemetry_service.dart';

class AppAuditScreen extends StatelessWidget {
  final Map<String, dynamic> telemetry;

  const AppAuditScreen({super.key, required this.telemetry});

  @override
  Widget build(BuildContext context) {
    final int trojanCount = telemetry["trojan_risk_count"] ?? 0;
    final int stalkerCount = telemetry["stalkerware_risk_count"] ?? 0;
    final int totalDangerous = telemetry["dangerous_permissions_count"] ?? 0;
    final List<dynamic> trojanApps = telemetry["flagged_trojan_apps"] as List<dynamic>? ?? [];
    final List<dynamic> stalkerApps = telemetry["flagged_stalker_apps"] as List<dynamic>? ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text('Application Security Audit', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: const Color(0xFF161E2E),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildSummaryCard(totalDangerous, trojanCount, stalkerCount),
          const SizedBox(height: 24),

          _buildSectionHeader('SMS INTERCEPTION THREAT PROFILES', Icons.message_outlined, Colors.amberAccent),
          const SizedBox(height: 6),
          const Text(
            'Apps holding active runtime access to read SMS and Internet simultaneously (Banking Trojan profile).',
            style: TextStyle(fontSize: 11, color: Colors.white38),
          ),
          const SizedBox(height: 12),
          if (trojanApps.isEmpty)
            _buildEmptyAlert('No third-party apps holding active SMS interception grants.')
          else
            _buildAppList(trojanApps, Icons.security, Colors.amberAccent),

          const SizedBox(height: 24),

          _buildSectionHeader('BACKGROUND SURVEILLANCE PROFILES', Icons.visibility_outlined, Colors.redAccent),
          const SizedBox(height: 6),
          const Text(
            'Apps holding active Camera/Microphone + Precise GPS with Auto-boot on launch capabilities.',
            style: TextStyle(fontSize: 11, color: Colors.white38),
          ),
          const SizedBox(height: 12),
          if (stalkerApps.isEmpty)
            _buildEmptyAlert('No third-party apps matching persistent surveillance bundles.')
          else
            _buildAppList(stalkerApps, Icons.remove_red_eye_outlined, Colors.redAccent),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(int totalDangerous, int trojanCount, int stalkerCount) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF161E2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('Dangerous Grants', '$totalDangerous', Colors.white),
          Container(width: 1, height: 36, color: Colors.white10),
          _buildStatItem('SMS Bundles', '$trojanCount', trojanCount > 0 ? Colors.amberAccent : const Color(0xFF10B981)),
          Container(width: 1, height: 36, color: Colors.white10),
          _buildStatItem('Surveillance', '$stalkerCount', stalkerCount > 0 ? Colors.redAccent : const Color(0xFF10B981)),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.white54)),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color, letterSpacing: 1)),
      ],
    );
  }

  Widget _buildEmptyAlert(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161E2E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_outlined, color: Color(0xFF10B981), size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: Color(0xFF10B981), fontSize: 11, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Widget _buildAppList(List<dynamic> apps, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF161E2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: apps.map((item) {
          String appName = '';
          String? packageName;

          if (item is Map) {
            appName = item['appName']?.toString() ?? 'Unknown App';
            packageName = item['packageName']?.toString();
          } else {
            appName = item.toString();
          }

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(appName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      if (packageName != null)
                        Text(packageName, style: const TextStyle(fontSize: 10, color: Colors.white38)),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => TelemetryService.openSystemSetting('APP_PERMISSIONS', packageName: packageName),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color.withOpacity(0.15),
                    foregroundColor: color,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  child: const Text('Manage', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}