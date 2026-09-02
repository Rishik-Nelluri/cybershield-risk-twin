import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/risk_assessment.dart';
import 'screens/app_audit_screen.dart';
import 'screens/kernel_integrity_screen.dart';
import 'screens/simulation_screen.dart';
import 'services/database_service.dart';
import 'services/local_risk_engine.dart';
import 'services/report_service.dart';
import 'services/telemetry_service.dart';
import 'services/watchdog_service.dart';
import 'screens/network_surface_screen.dart';
import 'services/whitelist_service.dart';
import 'services/theme_service.dart';
import 'screens/lock_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await WatchdogService.initializeWatchdog();
  await ThemeService.initialize();
  runApp(const CyberShieldApp());
}

class CyberShieldApp extends StatelessWidget {
  const CyberShieldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.themeNotifier,
      builder: (context, mode, child) {
        return MaterialApp(
          title: 'CyberShield',
          debugShowCheckedModeBanner: false,
          theme: ThemeService.lightTheme,
          darkTheme: ThemeService.darkTheme,
          themeMode: mode,
          home: const LockScreen(),
        );
      },
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  bool _isLoading = false;
  RiskAssessment? _assessment;
  String? _errorMessage;

  // Hygiene Configuration State
  bool _twoFactorEnabled = false;
  bool _usesReusedPasswords = true;
  bool _isVpnActive = false;
  bool _watchdogEnabled = true;
  Map<String, dynamic> _lastTelemetry = {};

  late Future<List<ScanRecord>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _loadWatchdogState();
    _loadHygieneState();
    _loadHistory();
    // Auto-scan on App Launch
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runAssessment();
    });
  }

  void _loadHistory() {
    setState(() {
      _historyFuture = DatabaseService.getRecentScans();
    });
  }

  Future<void> _loadWatchdogState() async {
    final enabled = await WatchdogService.isWatchdogEnabled();
    setState(() {
      _watchdogEnabled = enabled;
    });
  }

  Future<void> _loadHygieneState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _twoFactorEnabled = prefs.getBool('two_factor_enabled') ?? false;
      _usesReusedPasswords = prefs.getBool('uses_reused_passwords') ?? true;
      _isVpnActive = prefs.getBool('is_vpn_active') ?? false;
    });
  }

  Future<void> _saveHygieneState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('two_factor_enabled', _twoFactorEnabled);
    await prefs.setBool('uses_reused_passwords', _usesReusedPasswords);
    await prefs.setBool('is_vpn_active', _isVpnActive);
  }

  Future<void> _runAssessment() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final liveTelemetry = await TelemetryService.getLiveDeviceTelemetry();
      _lastTelemetry = liveTelemetry;

      final telemetryPayload = {
        "is_rooted": liveTelemetry["is_rooted"] ?? false,
        "screen_lock_enabled": liveTelemetry["screen_lock_enabled"] ?? true,
        "developer_options_enabled": liveTelemetry["developer_options_enabled"] ?? false,
        "dangerous_permissions_count": liveTelemetry["dangerous_permissions_count"] ?? 0,
        "trojan_risk_count": liveTelemetry["trojan_risk_count"] ?? 0,
        "stalkerware_risk_count": liveTelemetry["stalkerware_risk_count"] ?? 0,
        "flagged_trojan_apps": liveTelemetry["flagged_trojan_apps"] ?? [],
        "flagged_stalker_apps": liveTelemetry["flagged_stalker_apps"] ?? [],
        "wifi_security_type": liveTelemetry["wifi_security_type"] ?? "WPA2",
        "dns_servers": liveTelemetry["dns_servers"] ?? [],
        "is_captive_portal": liveTelemetry["is_captive_portal"] ?? false,
        "is_vpn_active": _isVpnActive,
        "two_factor_enabled": _twoFactorEnabled,
        "uses_reused_passwords": _usesReusedPasswords,
      };

      final whitelistedPackages = await WhitelistService.getWhitelistedPackages();

      final result = LocalRiskEngine.assessRisk(
        telemetryPayload,
        whitelistedPackages: whitelistedPackages,
      );

      await DatabaseService.insertScan(result);

      setState(() {
        _assessment = result;
        _isLoading = false;
      });
      _loadHistory(); // Refresh history after scan
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Color _getSafetyColor(double safetyScore) {
    if (safetyScore >= 90) return const Color(0xFF10B981);
    if (safetyScore >= 70) return const Color(0xFF0EA5E9);
    if (safetyScore >= 40) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  // ============== TAB BUILDERS ==============

  Widget _buildHomeTab() {
    final theme = Theme.of(context);

    if (_isLoading && _assessment == null) {
      return Center(
        child: CircularProgressIndicator(color: theme.colorScheme.primary),
      );
    }

    return RefreshIndicator(
      onRefresh: _runAssessment,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_assessment != null) ...[
              _buildHeroSafetyCard(_assessment!),
              const SizedBox(height: 24),
              _buildRemediationSection(),
              const SizedBox(height: 24),
              _buildLiveProtectionPills(),
            ],
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.error.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: theme.colorScheme.error),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProtectionTab() {
    final int trojans = _lastTelemetry["trojan_risk_count"] ?? 0;
    final int stalker = _lastTelemetry["stalkerware_risk_count"] ?? 0;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Diagnostic Modules', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.titleLarge?.color)),
        const SizedBox(height: 16),
        _buildModuleCard(
          icon: Icons.apps_outlined,
          title: 'App Privacy',
          subtitle: '$trojans SMS Interception • $stalker Surveillance profiles',
          onTap: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (context) => AppAuditScreen(telemetry: _lastTelemetry)));
            _runAssessment();
          },
        ),
        const SizedBox(height: 12),
        _buildModuleCard(
          icon: Icons.memory_outlined,
          title: 'Device Health',
          subtitle: 'Linux root checks, Hardware keystore lock & DNS interfaces',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => KernelIntegrityScreen(telemetry: _lastTelemetry))),
        ),
        const SizedBox(height: 12),
        _buildModuleCard(
          icon: Icons.wifi_outlined,
          title: 'Wi-Fi Safety',
          subtitle: 'Gateway exposure, DNS leaks & live subnet host probing',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => NetworkSurfaceScreen(telemetry: _lastTelemetry))),
        ),
        const SizedBox(height: 12),
        _buildModuleCard(
          icon: Icons.hub_outlined,
          title: 'Threat Simulator',
          subtitle: '${_assessment?.scenarios.length ?? 0} active exploit simulation chains',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => SimulationScreen(scenarios: _assessment?.scenarios ?? []))),
        ),
      ],
    );
  }

  Widget _buildActivityTab() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _assessment == null ? null : () => ReportService.exportPdfReport(assessment: _assessment!, telemetry: _lastTelemetry),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('Export PDF', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444).withOpacity(0.15),
                    foregroundColor: const Color(0xFFEF4444),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _assessment == null ? null : () => ReportService.shareJsonReport(assessment: _assessment!, telemetry: _lastTelemetry),
                  icon: const Icon(Icons.code, size: 18),
                  label: const Text('Export JSON', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF38BDF8).withOpacity(0.15),
                    foregroundColor: const Color(0xFF38BDF8),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Historical Scan Log', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.textTheme.titleLarge?.color)),
              IconButton(
                icon: Icon(Icons.delete_outline, color: theme.iconTheme.color),
                tooltip: 'Clear History',
                onPressed: () async {
                  await DatabaseService.clearHistory();
                  _loadHistory();
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<ScanRecord>>(
              future: _historyFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final records = snapshot.data ?? [];
                if (records.isEmpty) {
                  return Center(
                    child: Text(
                      'No recorded scans yet.\nScans will appear here automatically.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5), fontSize: 13, height: 1.4),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final record = records[index];
                    final color = _getSafetyColor(record.score);
                    String dateStr;
                    try {
                      final dt = DateTime.parse(record.timestamp).toLocal();
                      dateStr = DateFormat('MMM dd, hh:mm a').format(dt);
                    } catch (_) {
                      dateStr = record.timestamp;
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            record.score.toStringAsFixed(0),
                            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        title: Text(record.level, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
                        subtitle: Text(dateStr, style: TextStyle(fontSize: 11, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5))),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTab() {
    final theme = Theme.of(context);
    final currentMode = ThemeService.themeNotifier.value;
    final isDark = currentMode == ThemeMode.dark || (currentMode == ThemeMode.system && Theme.of(context).brightness == Brightness.dark);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('App Appearance', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: theme.textTheme.titleLarge?.color)),
        const SizedBox(height: 12),
        _buildSwitchTile(
          title: 'Dark Mode',
          subtitle: 'Switch between light and dark UI themes',
          icon: Icons.brightness_6,
          value: isDark,
          activeColor: theme.colorScheme.primary,
          onChanged: (val) {
            ThemeService.setThemeMode(val ? ThemeMode.dark : ThemeMode.light);
          },
        ),
        const SizedBox(height: 24),
        Text('App Security', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: theme.textTheme.titleLarge?.color)),
        const SizedBox(height: 12),
        _buildActionTile(
          title: 'Master PIN',
          subtitle: 'Change your lock screen PIN',
          icon: Icons.password,
          onTap: _showChangePinDialog,
        ),
        const SizedBox(height: 24),
        Text('Automated Monitoring', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: theme.textTheme.titleLarge?.color)),
        const SizedBox(height: 12),
        _buildSwitchTile(
          title: 'Posture Watchdog',
          subtitle: 'Background change detection & alerts',
          icon: Icons.remove_red_eye_outlined,
          value: _watchdogEnabled,
          activeColor: const Color(0xFF38BDF8),
          onChanged: (val) async {
            setState(() => _watchdogEnabled = val);
            await WatchdogService.setWatchdogEnabled(val);
          },
        ),
        const SizedBox(height: 24),
        Text('Security Habits (Simulator)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: theme.textTheme.titleLarge?.color)),
        const SizedBox(height: 12),
        _buildSwitchTile(
          title: 'Two-Factor Authentication',
          subtitle: 'Active across primary email and credentials',
          icon: Icons.verified_user_outlined,
          value: _twoFactorEnabled,
          activeColor: const Color(0xFF38BDF8),
          onChanged: (val) {
            setState(() => _twoFactorEnabled = val);
            _saveHygieneState();
            _runAssessment();
          },
        ),
        const SizedBox(height: 10),
        _buildSwitchTile(
          title: 'Password Reuse Practice',
          subtitle: 'Shared passwords across multiple portals',
          icon: Icons.lock_reset,
          value: _usesReusedPasswords,
          activeColor: Colors.redAccent,
          onChanged: (val) {
            setState(() => _usesReusedPasswords = val);
            _saveHygieneState();
            _runAssessment();
          },
        ),
        const SizedBox(height: 10),
        _buildSwitchTile(
          title: 'Active VPN Tunnel',
          subtitle: 'Simulate active encrypted WireGuard tunnel',
          icon: Icons.vpn_key_outlined,
          value: _isVpnActive,
          activeColor: const Color(0xFF38BDF8),
          onChanged: (val) {
            setState(() => _isVpnActive = val);
            _saveHygieneState();
            _runAssessment();
          },
        ),
      ],
    );
  }

  
  Widget _buildActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Icon(icon, color: Theme.of(context).iconTheme.color, size: 24),
        title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5))),
        trailing: Icon(Icons.arrow_forward_ios, size: 14, color: Theme.of(context).iconTheme.color?.withOpacity(0.3)),
      ),
    );
  }

  void _showChangePinDialog() {
    final TextEditingController controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Master PIN'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'New 4-digit PIN',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.length == 4) {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('master_pin', controller.text);
                if (mounted) Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Master PIN updated!')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
// ============== WIDGET HELPERS ==============

  Widget _buildHeroSafetyCard(RiskAssessment assessment) {
    final theme = Theme.of(context);
    final riskColor = _getSafetyColor(assessment.safetyScore);
    final scoreNorm = (assessment.safetyScore / 100).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: riskColor.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: riskColor.withOpacity(0.08),
            blurRadius: 24,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: riskColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  assessment.riskLevel.toUpperCase(),
                  style: TextStyle(color: riskColor, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 180,
                height: 180,
                child: CircularProgressIndicator(
                  value: scoreNorm,
                  strokeWidth: 14,
                  backgroundColor: theme.dividerColor,
                  valueColor: AlwaysStoppedAnimation<Color>(riskColor),
                  strokeCap: StrokeCap.round,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${assessment.safetyScore.toStringAsFixed(0)}%',
                    style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: riskColor),
                  ),
                  Text('Protected', style: TextStyle(fontSize: 14, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.54), fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLiveProtectionPills() {
    final theme = Theme.of(context);
    final bool devOptions = _lastTelemetry["developer_options_enabled"] ?? false;
    final bool screenLock = _lastTelemetry["screen_lock_enabled"] ?? true;
    final String wifiType = _lastTelemetry["wifi_security_type"] ?? "WPA2";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Live Telemetry',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: theme.textTheme.titleLarge?.color),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildPill('Screen Lock', screenLock ? Icons.lock : Icons.lock_open, screenLock ? Colors.green : Colors.red),
            _buildPill('Developer Mode', devOptions ? Icons.adb : Icons.shield, devOptions ? Colors.red : Colors.green),
            _buildPill('Wi-Fi: $wifiType', Icons.wifi, wifiType == 'OPEN' || wifiType == 'NONE' ? Colors.orange : Colors.green),
            _buildPill('Watchdog', Icons.remove_red_eye, _watchdogEnabled ? Colors.green : Colors.grey),
          ],
        ),
      ],
    );
  }

  Widget _buildPill(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _buildRemediationSection() {
    final List<Widget> actionTiles = [];
    final bool devOptions = _lastTelemetry["developer_options_enabled"] ?? false;
    final bool screenLock = _lastTelemetry["screen_lock_enabled"] ?? true;

    if (devOptions) {
      actionTiles.add(_buildFixTile(
        title: 'Developer Options Active',
        subtitle: 'USB Debugging exposes ADB surface to malicious hosts',
        buttonLabel: 'Turn Off',
        onTap: () => TelemetryService.openSystemSetting('DEVELOPER'),
      ));
    }

    if (!screenLock) {
      actionTiles.add(_buildFixTile(
        title: 'No Screen Lock Configured',
        subtitle: 'Device storage lacks secure hardware encryption lock',
        buttonLabel: 'Configure',
        onTap: () => TelemetryService.openSystemSetting('SECURITY'),
      ));
    }

    actionTiles.add(_buildFixTile(
      title: 'App Permissions Audit',
      subtitle: 'Audit third-party apps holding camera, SMS, and sensor grants',
      buttonLabel: 'Audit',
      onTap: () => TelemetryService.openSystemSetting('APP_PERMISSIONS'),
    ));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Action Recommendations',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.titleLarge?.color),
        ),
        const SizedBox(height: 12),
        ...actionTiles,
      ],
    );
  }

  Widget _buildFixTile({
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF38BDF8).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.build_circle_outlined, color: Color(0xFF38BDF8), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).textTheme.bodyLarge?.color)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5))),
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

  Widget _buildModuleCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF38BDF8).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF38BDF8), size: 22),
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Theme.of(context).textTheme.bodyLarge?.color)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(subtitle, style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6))),
        ),
        trailing: Icon(Icons.arrow_forward_ios, size: 14, color: Theme.of(context).iconTheme.color?.withOpacity(0.3)),
        onTap: onTap,
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required Color activeColor,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).iconTheme.color, size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5))),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: activeColor,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  // ============== SCAFFOLD & NAVIGATION ==============

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final currentMode = ThemeService.themeNotifier.value;
    final isDark = currentMode == ThemeMode.dark || (currentMode == ThemeMode.system && theme.brightness == Brightness.dark);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield, color: theme.colorScheme.primary, size: 22),
            const SizedBox(width: 10),
            Text('CYBERSHIELD', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 17, color: theme.textTheme.titleLarge?.color)),
          ],
        ),
        centerTitle: false,
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              icon: Icon(Icons.refresh, color: theme.iconTheme.color),
              tooltip: 'Rescan Device',
              onPressed: _runAssessment,
            ),
          IconButton(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode, color: theme.iconTheme.color),
            tooltip: 'Toggle Theme',
            onPressed: () {
              ThemeService.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomeTab(),
          _buildProtectionTab(),
          _buildActivityTab(),
          _buildSettingsTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundColor: theme.colorScheme.surface,
        indicatorColor: theme.colorScheme.primary.withOpacity(0.15),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Protection',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Activity',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}