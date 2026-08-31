// lib/screens/kernel_integrity_screen.dart
import 'package:flutter/material.dart';
import '../services/telemetry_service.dart';

class KernelIntegrityScreen extends StatelessWidget {
  final Map<String, dynamic> telemetry;

  const KernelIntegrityScreen({super.key, required this.telemetry});

  @override
  Widget build(BuildContext context) {
    final bool isRooted = telemetry["is_rooted"] ?? false;
    final bool screenLock = telemetry["screen_lock_enabled"] ?? true;
    final bool devOptions = telemetry["developer_options_enabled"] ?? false;
    final List<dynamic> dnsList = telemetry["dns_servers"] as List<dynamic>? ?? [];
    final String wifiType = telemetry["wifi_security_type"] ?? "WPA2";
    final bool isCaptive = telemetry["is_captive_portal"] ?? false;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text('Kernel & System Integrity', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: const Color(0xFF161E2E),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildCardHeader('HARDWARE & KERNEL STATUS', Icons.memory),
          const SizedBox(height: 10),
          _buildInfoContainer([
            _buildRow('Linux Root (`su` Binary)', isRooted ? 'DETECTED / COMPROMISED' : 'ENFORCING / CLEAN', isRooted),
            _buildRow('Hardware Keystore FBE Lock', screenLock ? 'CONFIGURED & SECURE' : 'UNSECURED (No PIN/Pattern)', !screenLock),
            _buildRow('Android Debug Bridge (ADB)', devOptions ? 'ACTIVE (Attack Surface)' : 'DISABLED (Secure)', devOptions),
          ]),

          const SizedBox(height: 24),

          _buildCardHeader('NETWORK & RESOLVER INTERFACES', Icons.travel_explore),
          const SizedBox(height: 10),
          _buildInfoContainer([
            _buildRow('Active DNS Resolvers', dnsList.isNotEmpty ? dnsList.join(', ') : 'Standard Gateway', false),
            _buildRow('Wi-Fi Layer 2 Protocol', wifiType, wifiType == 'OPEN'),
            _buildRow('Captive Portal State', isCaptive ? 'ACTIVE / INTERCEPTED' : 'CLEAR', isCaptive),
          ]),

          const SizedBox(height: 24),

          _buildCardHeader('HARDWARE REMEDIATIONS', Icons.build_circle_outlined),
          const SizedBox(height: 10),
          if (devOptions)
            _buildRemediationTile(
              'Developer Options Active',
              'Disable USB debugging to secure device against physical ADB exploits.',
              'Turn Off',
              () => TelemetryService.openSystemSetting('DEVELOPER'),
            ),
          if (!screenLock)
            _buildRemediationTile(
              'Hardware Screen Lock Unset',
              'Set a biometric pattern or PIN to encrypt device storage with Keymaster.',
              'Set Lock',
              () => TelemetryService.openSystemSetting('SECURITY'),
            ),
        ],
      ),
    );
  }

  Widget _buildCardHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF38BDF8)),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white70, letterSpacing: 1.1)),
      ],
    );
  }

  Widget _buildInfoContainer(List<Widget> rows) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF161E2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(children: rows),
    );
  }

  Widget _buildRow(String label, String value, bool isWarn) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.white60))),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isWarn ? Colors.redAccent : const Color(0xFF10B981),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemediationTile(String title, String subtitle, String buttonLabel, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161E2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.white38)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF38BDF8).withOpacity(0.15),
              foregroundColor: const Color(0xFF38BDF8),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(buttonLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}