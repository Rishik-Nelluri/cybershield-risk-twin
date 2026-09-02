// lib/main.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/risk_assessment.dart';
import 'screens/app_audit_screen.dart';
import 'screens/history_screen.dart';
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
          home: const DashboardScreen(),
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
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  bool _isLoading = false;
  RiskAssessment? _assessment;
  String? _errorMessage;

  // Hygiene Configuration State
  bool _twoFactorEnabled = false;
  bool _usesReusedPasswords = true;
  bool _isVpnActive = false;
  bool _watchdogEnabled = true;
  Map<String, dynamic> _lastTelemetry = {};

  @override
  void initState() {
    super.initState();
    _loadWatchdogState();
    _loadHygieneState();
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

      // Fetch user-whitelisted packages from local storage
      final whitelistedPackages = await WhitelistService.getWhitelistedPackages();

      // Pass whitelist into the deterministic risk engine
      final result = LocalRiskEngine.assessRisk(
        telemetryPayload,
        whitelistedPackages: whitelistedPackages,
      );

      await DatabaseService.insertScan(result);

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

  void _showPostureConfigModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Theme.of(context).dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Security Hygiene Toggles',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Simulate account habits to assess compound risk',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5)),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  _buildSwitchTile(
                    'Two-Factor Authentication (2FA)',
                    'Active across primary email and credentials',
                    Icons.verified_user_outlined,
                    _twoFactorEnabled,
                    const Color(0xFF38BDF8),
                    (val) {
                      setModalState(() => _twoFactorEnabled = val);
                      setState(() => _twoFactorEnabled = val);
                      _saveHygieneState();
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildSwitchTile(
                    'Password Reuse Practice',
                    'Shared passwords across multiple portals',
                    Icons.lock_reset,
                    _usesReusedPasswords,
                    Colors.redAccent,
                    (val) {
                      setModalState(() => _usesReusedPasswords = val);
                      setState(() => _usesReusedPasswords = val);
                      _saveHygieneState();
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildSwitchTile(
                    'Active VPN Tunnel',
                    'Simulate active encrypted WireGuard tunnel',
                    Icons.vpn_key_outlined,
                    _isVpnActive,
                    const Color(0xFF38BDF8),
                    (val) {
                      setModalState(() => _isVpnActive = val);
                      setState(() => _isVpnActive = val);
                      _saveHygieneState();
                    },
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _runAssessment();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: Text('Apply & Recalculate Posture', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showExportDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(color: Theme.of(context).dividerColor, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              Text('Export Audit Report', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('Generate on-device audit documentation:', style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5))),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined, color: Colors.redAccent),
                title: Text('Export Executive PDF Report', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: Text('Branded, styled PDF document with tables & exploit graphs', style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5))),
                onTap: () {
                  Navigator.pop(context);
                  ReportService.exportPdfReport(assessment: _assessment!, telemetry: _lastTelemetry);
                },
              ),
              ListTile(
                leading: const Icon(Icons.code, color: Color(0xFF38BDF8)),
                title: Text('Export Machine-Readable JSON', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: Text('Complete raw telemetry schema with MITRE ATT&CK arrays', style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5))),
                onTap: () {
                  Navigator.pop(context);
                  ReportService.shareJsonReport(assessment: _assessment!, telemetry: _lastTelemetry);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    IconData icon,
    bool value,
    Color activeColor,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).iconTheme.color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5))),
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

  Color _getSafetyColor(double safetyScore) {
    if (safetyScore >= 90) return const Color(0xFF10B981);
    if (safetyScore >= 70) return const Color(0xFF0EA5E9);
    if (safetyScore >= 40) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildNavDrawer(),
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.menu, color: theme.iconTheme.color),
          tooltip: 'Navigation Menu',
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield, color: theme.colorScheme.primary, size: 20),
            const SizedBox(width: 8),
            Text('CYBERSHIELD', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.5, fontSize: 16, color: theme.textTheme.titleLarge?.color)),
          ],
        ),
        centerTitle: true,
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.history, color: theme.iconTheme.color),
            tooltip: 'Scan History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.tune, color: theme.iconTheme.color),
            tooltip: 'Configure Hygiene',
            onPressed: _showPostureConfigModal,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_assessment != null) ...[
              _buildModernGaugeCard(_assessment!),
              const SizedBox(height: 20),
              _buildMetricsGrid(_assessment!.breakdown),
              const SizedBox(height: 20),
              _buildNavigationHub(),
              const SizedBox(height: 20),
              _buildRemediationSection(),
            ],

            if (_assessment == null && !_isLoading && _errorMessage == null)
              _buildEmptyStateCard(),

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

            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _runAssessment,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.radar, size: 20),
                    label: Text(
                      _isLoading ? 'Checking Device...' : 'Check My Device',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 4,
                      shadowColor: theme.colorScheme.primary.withOpacity(0.4),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: IconButton(
                    padding: const EdgeInsets.all(14),
                    icon: Icon(Icons.tune, color: theme.colorScheme.primary),
                    tooltip: 'Configure Hygiene',
                    onPressed: _showPostureConfigModal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildNavDrawer() {
    final theme = Theme.of(context);
    final double score = _assessment?.safetyScore ?? 0.0;
    final String level = _assessment?.riskLevel ?? 'UNAUDITED';
    final Color riskColor = _assessment != null ? _getSafetyColor(score) : theme.dividerColor;

    return Drawer(
      backgroundColor: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(bottom: BorderSide(color: theme.dividerColor)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.security, color: theme.colorScheme.primary, size: 26),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: riskColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: riskColor.withOpacity(0.4)),
                        ),
                        child: Text(
                          level,
                          style: TextStyle(color: riskColor, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('CYBERSHIELD', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: theme.textTheme.titleLarge?.color)),
                  const SizedBox(height: 4),
                  Text(
                    _assessment != null ? 'Safety Score: ${score.toStringAsFixed(1)} / 100' : 'No scans performed this session',
                    style: TextStyle(fontSize: 11, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.54)),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text('DEDICATED MODULES', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5), letterSpacing: 1.2)),
                  ),
                  _buildDrawerActionTile(
                    icon: Icons.apps_outage,
                    title: 'App Privacy',
                    subtitle: 'SMS bundles & surveillance permissions',
                    onTap: () async {
                      Navigator.pop(context);
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AppAuditScreen(telemetry: _lastTelemetry),
                        ),
                      );
                      _runAssessment(); // Automatically rescans when you press back
                    },
                  ),
                  _buildDrawerActionTile(
                    icon: Icons.memory,
                    title: 'Device Health',
                    subtitle: 'Root checks, Keystore & DNS interfaces',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (context) => KernelIntegrityScreen(telemetry: _lastTelemetry)));
                    },
                  ),
                  _buildDrawerActionTile(
                    icon: Icons.wifi_find,
                    title: 'Wi-Fi Safety',
                    subtitle: 'Subnet hosts, gateway probing & DNS checks',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (context) => NetworkSurfaceScreen(telemetry: _lastTelemetry)));
                    },
                  ),
                  _buildDrawerActionTile(
                    icon: Icons.hub_outlined,
                    title: 'Threat Simulator',
                    subtitle: 'Adversary exploit paths & mitigations',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (context) => SimulationScreen(scenarios: _assessment?.scenarios ?? [])));
                    },
                  ),

                  Divider(height: 24, color: Theme.of(context).dividerColor),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text('SECURITY OPERATIONS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5), letterSpacing: 1.2)),
                  ),
                  
                  // Background Watchdog Toggle Tile
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Theme.of(context).dividerColor),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.remove_red_eye_outlined, size: 18, color: Color(0xFF38BDF8)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Posture Watchdog', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodyLarge?.color)),
                              Text('Background change detection', style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5))),
                            ],
                          ),
                        ),
                        Switch(
                          value: _watchdogEnabled,
                          activeColor: const Color(0xFF38BDF8),
                          onChanged: (val) async {
                            setState(() => _watchdogEnabled = val);
                            await WatchdogService.setWatchdogEnabled(val);
                          },
                        ),
                      ],
                    ),
                  ),

                  // Immediate Trigger Test Tile
                  _buildDrawerActionTile(
                    icon: Icons.notifications_active_outlined,
                    title: 'Test Background Trigger',
                    subtitle: 'Force immediate WorkManager alert',
                    onTap: () async {
                      Navigator.pop(context);
                      await WatchdogService.triggerTestWatchdog();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Watchdog execution queued. Check your notification shade!'),
                          backgroundColor: Theme.of(context).colorScheme.inverseSurface,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),

                  _buildDrawerActionTile(
                    icon: Icons.ios_share,
                    title: 'Export Audit Report',
                    subtitle: 'Share JSON or Text compliance summary',
                    onTap: () {
                      Navigator.pop(context);
                      if (_assessment == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Please run a security scan first.')),
                        );
                        return;
                      }
                      _showExportDialog();
                    },
                  ),
                  _buildDrawerActionTile(
                    icon: Icons.history,
                    title: 'Scan History & Trends',
                    subtitle: 'Review timeline & trajectory graphs',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoryScreen()));
                    },
                  ),
                  _buildDrawerActionTile(
                    icon: Icons.tune,
                    title: 'Threat Simulator',
                    subtitle: 'Simulate credential & MFA attack models',
                    onTap: () {
                      Navigator.pop(context);
                      _showPostureConfigModal();
                    },
                  ),
                  _buildDrawerActionTile(
                    icon: Icons.brightness_6,
                    title: 'Toggle Theme',
                    subtitle: 'Switch between light and dark modes',
                    onTap: () {
                      final currentMode = ThemeService.themeNotifier.value;
                      final isDark = currentMode == ThemeMode.dark || 
                                     (currentMode == ThemeMode.system && Theme.of(context).brightness == Brightness.dark);
                      ThemeService.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildDrawerActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF38BDF8).withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: const Color(0xFF38BDF8), size: 18),
      ),
      title: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodyLarge?.color)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5))),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  Widget _buildEmptyStateCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF38BDF8).withOpacity(0.08),
            ),
            child: const Icon(Icons.shield_outlined, size: 54, color: Color(0xFF38BDF8)),
          ),
          const SizedBox(height: 20),
          Text(
            'Ready to Check Your Device',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Run a security scan to build your live risk posture across all device vectors.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5), height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildModernGaugeCard(RiskAssessment assessment) {
    final theme = Theme.of(context);
    final riskColor = _getSafetyColor(assessment.safetyScore);
    final scoreNorm = (assessment.safetyScore / 100).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: riskColor.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: riskColor.withOpacity(0.08),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SAFETY SCORE',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.54), letterSpacing: 1.2),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: riskColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  assessment.riskLevel,
                  style: TextStyle(color: riskColor, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: CircularProgressIndicator(
                  value: scoreNorm,
                  strokeWidth: 10,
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
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: riskColor),
                  ),
                  Text('Protected', style: TextStyle(fontSize: 12, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.54), fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
          if (assessment.compoundPenalty > 0) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.orangeAccent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'Recommendations & Alerts: -${assessment.compoundPenalty} pts',
                    style: TextStyle(color: Colors.orangeAccent, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(ScoreBreakdown breakdown) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Telemetry Vectors',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: theme.textTheme.titleLarge?.color),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildMetricTile('Device Health', breakdown.device, Icons.phone_android)),
            const SizedBox(width: 12),
            Expanded(child: _buildMetricTile('App Privacy', breakdown.permissions, Icons.apps_outage)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildMetricTile('Wi-Fi Safety', breakdown.network, Icons.wifi_protected_setup)),
            const SizedBox(width: 12),
            Expanded(child: _buildMetricTile('Security Habits', breakdown.hygiene, Icons.fingerprint)),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricTile(String title, double score, IconData icon) {
    final theme = Theme.of(context);
    final safetyScore = 100.0 - score;
    final color = _getSafetyColor(safetyScore);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 18, color: theme.colorScheme.primary),
              Text(
                '${safetyScore.toInt()}%',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(title, style: TextStyle(fontSize: 12, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: safetyScore / 100,
              backgroundColor: theme.dividerColor,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 4,
            ),
          ),
        ],
      ),
    );
  }

 Widget _buildNavigationHub() {
    final int trojans = _lastTelemetry["trojan_risk_count"] ?? 0;
    final int stalker = _lastTelemetry["stalkerware_risk_count"] ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Security Modules', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.titleLarge?.color)),
        const SizedBox(height: 12),
        _buildHubCard(
          icon: Icons.apps_outage,
          title: 'App Privacy',
          subtitle: '$trojans SMS Interception • $stalker Surveillance profiles',
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AppAuditScreen(telemetry: _lastTelemetry),
              ),
            );
            _runAssessment(); // Recalculates risk score when returning from whitelist screen
          },
        ),
        const SizedBox(height: 10),
        _buildHubCard(
          icon: Icons.memory,
          title: 'Device Health',
          subtitle: 'Linux root checks, Hardware keystore lock & DNS interfaces',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => KernelIntegrityScreen(telemetry: _lastTelemetry))),
        ),
        const SizedBox(height: 10),
        _buildHubCard(
          icon: Icons.wifi_find,
          title: 'Wi-Fi Safety',
          subtitle: 'Gateway exposure, DNS leaks & live subnet host probing',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => NetworkSurfaceScreen(telemetry: _lastTelemetry))),
        ),
        const SizedBox(height: 10),
        _buildHubCard(
          icon: Icons.hub_outlined,
          title: 'Threat Simulator',
          subtitle: '${_assessment?.scenarios.length ?? 0} active exploit simulation chains',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => SimulationScreen(scenarios: _assessment?.scenarios ?? []))),
        ),
      ],
    );
  }

  Widget _buildHubCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF38BDF8).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: const Color(0xFF38BDF8), size: 20),
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).textTheme.bodyLarge?.color)),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5))),
        trailing: Icon(Icons.arrow_forward_ios, size: 12, color: Theme.of(context).iconTheme.color?.withOpacity(0.3)),
        onTap: onTap,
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
          'One-Tap System Remediations',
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
            child: Text(buttonLabel, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}