// lib/screens/threat_surface_screen.dart
import 'package:flutter/material.dart';
import '../models/risk_assessment.dart';
import '../services/telemetry_service.dart';

class ThreatSurfaceScreen extends StatelessWidget {
  final Map<String, dynamic> telemetry;
  final List<AttackScenario> scenarios;

  const ThreatSurfaceScreen({
    super.key,
    required this.telemetry,
    required this.scenarios,
  });

  @override
  Widget build(BuildContext context) {
    final bool isRooted = telemetry["is_rooted"] ?? false;
    final int trojanCount = telemetry["trojan_risk_count"] ?? 0;
    final int stalkerCount = telemetry["stalkerware_risk_count"] ?? 0;
    final int totalDangerous = telemetry["dangerous_permissions_count"] ?? 0;
    final List<dynamic> trojanApps = telemetry["flagged_trojan_apps"] as List<dynamic>? ?? [];
    final List<dynamic> stalkerApps = telemetry["flagged_stalker_apps"] as List<dynamic>? ?? [];
    final List<dynamic> dnsList = telemetry["dns_servers"] as List<dynamic>? ?? [];
    final bool devOptions = telemetry["developer_options_enabled"] ?? false;
    final bool screenLock = telemetry["screen_lock_enabled"] ?? true;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text('Threat Surface & Simulations', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: const Color(0xFF161E2E),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Section 1: Kernel & OS Integrity
          _buildSectionHeader('KERNEL & SYSTEM INTEGRITY', Icons.memory),
          const SizedBox(height: 10),
          _buildCard([
            _buildStatusRow('Linux Kernel Root Status', isRooted ? 'COMPROMISED (su detected)' : 'ENFORCING (Protected)', isRooted),
            _buildStatusRow('Hardware Keystore Lock', screenLock ? 'SECURE (Hardware FBE)' : 'VULNERABLE (No PIN/Pattern)', !screenLock),
            _buildStatusRow('ADB Debug Interface', devOptions ? 'ACTIVE (Attack Surface)' : 'DISABLED (Protected)', devOptions),
            _buildStatusRow('Active DNS Resolvers', dnsList.isNotEmpty ? dnsList.join(', ') : 'Standard Gateway', false),
          ]),

          const SizedBox(height: 24),

          // Section 2: App Permissions Audit
          _buildSectionHeader('APPLICATION THREAT COMBINATORICS', Icons.apps_outage),
          const SizedBox(height: 10),
          _buildCard([
            _buildStatusRow('Total Dangerous Runtime Grants', '$totalDangerous active grants', totalDangerous > 10),
            _buildStatusRow('SMS Interception Bundle (SMS + Internet)', '$trojanCount apps flagged', trojanCount > 0),
            _buildStatusRow('Surveillance Bundle (Sensors + Location + Boot)', '$stalkerCount apps flagged', stalkerCount > 0),
          ]),

          if (trojanApps.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Apps with SMS Interception Access:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.amberAccent)),
            const SizedBox(height: 8),
            _buildAppList(trojanApps, Icons.message_outlined, Colors.amberAccent),
          ],

          if (stalkerApps.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Apps with Persistent Sensor Access:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.redAccent)),
            const SizedBox(height: 8),
            _buildAppList(stalkerApps, Icons.visibility_outlined, Colors.redAccent),
          ],

          const SizedBox(height: 24),

          // Section 3: Relocated Attack Simulations
          _buildSectionHeader('AWARENESS ATTACK SIMULATIONS', Icons.hub_outlined),
          const SizedBox(height: 12),
          if (scenarios.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF161E2E),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.verified_outlined, color: Color(0xFF10B981)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No critical exploit chains detected for current posture.',
                      style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                  ),
                ],
              ),
            )
          else
            ...scenarios.map((scenario) => _buildScenarioCard(scenario)).toList(),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF38BDF8)),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white70, letterSpacing: 1.1),
        ),
      ],
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF161E2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildStatusRow(String label, String value, bool isWarn) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.white60))),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isWarn ? Colors.amberAccent : const Color(0xFF10B981),
            ),
          ),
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
        children: apps.map((app) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(app.toString(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                ),
                ElevatedButton(
                  onPressed: () => TelemetryService.openSystemSetting('APP_PERMISSIONS'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color.withOpacity(0.12),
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

  Widget _buildScenarioCard(AttackScenario scenario) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF161E2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amberAccent.withOpacity(0.3)),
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
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.amberAccent),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  scenario.severity,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 9, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Exploit Chain Path:', style: TextStyle(fontSize: 11, color: Colors.white38, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...scenario.chain.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final step = entry.value;
            final isLast = idx == scenario.chain.length;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF38BDF8).withOpacity(0.15),
                      ),
                      child: Text('$idx', style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                    if (!isLast)
                      Container(width: 1.5, height: 16, color: Colors.white12),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(step, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.3)),
                  ),
                ),
              ],
            );
          }),
          const Divider(height: 20, color: Colors.white10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF10B981)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mitigation: ${scenario.mitigation}',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF10B981), height: 1.3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}