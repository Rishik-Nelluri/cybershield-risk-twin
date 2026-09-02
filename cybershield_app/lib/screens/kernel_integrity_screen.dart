// lib/screens/kernel_integrity_screen.dart
import 'package:flutter/material.dart';
import '../services/telemetry_service.dart';

class KernelIntegrityScreen extends StatelessWidget {
  final Map<String, dynamic> telemetry;

  const KernelIntegrityScreen({super.key, required this.telemetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    final bool isRooted = telemetry["is_rooted"] ?? false;
    final bool screenLock = telemetry["screen_lock_enabled"] ?? true;
    final bool devOptions = telemetry["developer_options_enabled"] ?? false;
    final List<dynamic> dnsList = telemetry["dns_servers"] as List<dynamic>? ?? [];
    final String wifiType = telemetry["wifi_security_type"] ?? "WPA2";
    final bool isCaptive = telemetry["is_captive_portal"] ?? false;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Device Health', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: theme.appBarTheme.backgroundColor ?? theme.cardColor,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildCardHeader('Device Status', Icons.memory, theme, colorScheme),
          const SizedBox(height: 10),
          _buildInfoContainer([
            _buildRow('Root Status', isRooted ? 'Rooted' : 'Secure', isRooted, theme, colorScheme),
            _buildRow('System Lock', screenLock ? 'Configured' : 'No Screen Lock', !screenLock, theme, colorScheme),
            _buildRow('Developer Tools', devOptions ? 'Enabled' : 'Disabled', devOptions, theme, colorScheme),
          ], theme),

          const SizedBox(height: 24),

          _buildCardHeader('Network Health', Icons.travel_explore, theme, colorScheme),
          const SizedBox(height: 10),
          _buildInfoContainer([
            _buildRow('DNS Servers', dnsList.isNotEmpty ? dnsList.join(', ') : 'Standard', false, theme, colorScheme),
            _buildRow('Wi-Fi Security', wifiType, wifiType == 'OPEN', theme, colorScheme),
            _buildRow('Captive Portal', isCaptive ? 'Detected' : 'Clear', isCaptive, theme, colorScheme),
          ], theme),

          const SizedBox(height: 24),

          _buildCardHeader('Action Required', Icons.build_circle_outlined, theme, colorScheme),
          const SizedBox(height: 10),
          if (devOptions)
            _buildRemediationTile(
              'Developer Tools Enabled',
              'Disable developer options to prevent unauthorized access.',
              'Fix in Settings',
              () => TelemetryService.openSystemSetting('DEVELOPER'),
              theme,
              colorScheme,
            ),
          if (!screenLock)
            _buildRemediationTile(
              'No System Lock',
              'Set a screen lock to secure your device.',
              'Fix in Settings',
              () => TelemetryService.openSystemSetting('SECURITY'),
              theme,
              colorScheme,
            ),
          if (!devOptions && screenLock)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Your device looks healthy! No actions required.',
                style: TextStyle(fontSize: 13, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardHeader(String title, IconData icon, ThemeData theme, ColorScheme colorScheme) {
    return Row(
      children: [
        Icon(icon, size: 16, color: colorScheme.primary),
        const SizedBox(width: 8),
        Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), letterSpacing: 1.1)),
      ],
    );
  }

  Widget _buildInfoContainer(List<Widget> rows, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(children: rows),
    );
  }

  Widget _buildRow(String label, String value, bool isWarn, ThemeData theme, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: 12, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6)))),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isWarn ? colorScheme.error : colorScheme.secondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemediationTile(String title, String subtitle, String buttonLabel, VoidCallback onTap, ThemeData theme, ColorScheme colorScheme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.primary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 11, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.4))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary.withOpacity(0.15),
              foregroundColor: colorScheme.primary,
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