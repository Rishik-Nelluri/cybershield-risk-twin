// lib/screens/app_audit_screen.dart
import 'package:flutter/material.dart';
import '../services/telemetry_service.dart';
import '../services/whitelist_service.dart';

class AppAuditScreen extends StatefulWidget {
  final Map<String, dynamic> telemetry;

  const AppAuditScreen({super.key, required this.telemetry});

  @override
  State<AppAuditScreen> createState() => _AppAuditScreenState();
}

class _AppAuditScreenState extends State<AppAuditScreen> {
  Set<String> _whitelisted = {};

  @override
  void initState() {
    super.initState();
    _loadWhitelist();
  }

  Future<void> _loadWhitelist() async {
    final set = await WhitelistService.getWhitelistedPackages();
    if (mounted) setState(() => _whitelisted = set);
  }

  Future<void> _toggleWhitelist(String pkg) async {
    await WhitelistService.togglePackageWhitelist(pkg);
    await _loadWhitelist();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    final int totalApps = widget.telemetry["total_apps"] ?? widget.telemetry["dangerous_permissions_count"] ?? 0;
    final List<dynamic> trojanApps = widget.telemetry["flagged_trojan_apps"] as List<dynamic>? ?? [];
    final List<dynamic> stalkerApps = widget.telemetry["flagged_stalker_apps"] as List<dynamic>? ?? [];

    final int activeTrojanCount = trojanApps.where((a) => !_whitelisted.contains(a is Map ? a['packageName'] : '')).length;
    final int activeStalkerCount = stalkerApps.where((a) => !_whitelisted.contains(a is Map ? a['packageName'] : '')).length;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('App Privacy', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: theme.appBarTheme.backgroundColor ?? theme.cardColor,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildSummaryCard(totalApps, activeTrojanCount, activeStalkerCount, theme, colorScheme),
          const SizedBox(height: 16),
          _buildWhitelistBanner(theme, colorScheme),
          const SizedBox(height: 24),

          _buildSectionHeader('Apps with SMS & Internet Access', Icons.message_outlined, colorScheme.primary, theme),
          const SizedBox(height: 6),
          Text(
            'These apps can read your messages and connect to the internet.',
            style: TextStyle(fontSize: 11, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6)),
          ),
          const SizedBox(height: 12),
          if (trojanApps.isEmpty)
            _buildEmptyAlert('No apps found with both SMS and internet access.', theme, colorScheme)
          else
            _buildAppList(trojanApps, Icons.security, colorScheme.primary, theme, colorScheme),

          const SizedBox(height: 24),

          _buildSectionHeader('Background Access Apps', Icons.visibility_outlined, colorScheme.error, theme),
          const SizedBox(height: 6),
          Text(
            'Apps that can access your camera, microphone, or location in the background.',
            style: TextStyle(fontSize: 11, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6)),
          ),
          const SizedBox(height: 12),
          if (stalkerApps.isEmpty)
            _buildEmptyAlert('No apps found with persistent background access.', theme, colorScheme)
          else
            _buildAppList(stalkerApps, Icons.remove_red_eye_outlined, colorScheme.error, theme, colorScheme),
        ],
      ),
    );
  }

  Widget _buildWhitelistBanner(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.primary.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_outlined, color: colorScheme.primary, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Tap the shield icon to trust an app and hide its warnings.',
              style: TextStyle(fontSize: 10.5, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(int totalApps, int trojanCount, int stalkerCount, ThemeData theme, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.primary.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('Total Apps', '$totalApps', theme.textTheme.bodyLarge?.color ?? Colors.black, theme),
          Container(width: 1, height: 36, color: theme.dividerColor),
          _buildStatItem('SMS Bundles', '$trojanCount', trojanCount > 0 ? colorScheme.primary : colorScheme.secondary, theme),
          Container(width: 1, height: 36, color: theme.dividerColor),
          _buildStatItem('Background Access', '$stalkerCount', stalkerCount > 0 ? colorScheme.error : colorScheme.secondary, theme),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color, ThemeData theme) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 10, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6))),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color, ThemeData theme) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color, letterSpacing: 0.8)),
      ],
    );
  }

  Widget _buildEmptyAlert(String text, ThemeData theme, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.secondary.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_outlined, color: colorScheme.secondary, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(color: colorScheme.secondary, fontSize: 11, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Widget _buildAppList(List<dynamic> apps, IconData icon, Color color, ThemeData theme, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor,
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

          final bool isWhitelisted = packageName != null && _whitelisted.contains(packageName);
          final textColor = theme.textTheme.bodyMedium?.color;

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(icon, size: 16, color: isWhitelisted ? colorScheme.secondary : color),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              appName,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                decoration: isWhitelisted ? TextDecoration.lineThrough : null,
                                color: isWhitelisted ? textColor?.withOpacity(0.5) : textColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isWhitelisted) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: colorScheme.secondary.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('TRUSTED', style: TextStyle(fontSize: 8.5, color: colorScheme.secondary, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ],
                      ),
                      if (packageName != null)
                        Text(packageName, style: TextStyle(fontSize: 10, color: textColor?.withOpacity(0.4))),
                    ],
                  ),
                ),
                if (packageName != null)
                  IconButton(
                    icon: Icon(
                      isWhitelisted ? Icons.verified : Icons.shield_outlined,
                      color: isWhitelisted ? colorScheme.secondary : textColor?.withOpacity(0.4),
                      size: 20,
                    ),
                    tooltip: isWhitelisted ? 'Remove from trusted' : 'Mark as trusted',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _toggleWhitelist(packageName!),
                  ),
                const SizedBox(width: 4),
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