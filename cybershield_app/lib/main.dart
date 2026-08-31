// lib/main.dart
import 'package:flutter/material.dart';
import 'models/risk_assessment.dart';
import 'screens/app_audit_screen.dart';
import 'screens/history_screen.dart';
import 'screens/kernel_integrity_screen.dart';
import 'screens/simulation_screen.dart';
import 'services/database_service.dart';
import 'services/local_risk_engine.dart';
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
        scaffoldBackgroundColor: const Color(0xFF0B0F19),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF38BDF8),
          surface: Color(0xFF161E2E),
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
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  bool _isLoading = false;
  RiskAssessment? _assessment;
  String? _errorMessage;

  // Hygiene Configuration State
  bool _twoFactorEnabled = false;
  bool _usesReusedPasswords = true;
  bool _isVpnActive = false;
  Map<String, dynamic> _lastTelemetry = {};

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

      final result = LocalRiskEngine.assessRisk(telemetryPayload);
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
      backgroundColor: const Color(0xFF161E2E),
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
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Security Hygiene Toggles',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Simulate account habits to assess compound risk',
                    style: TextStyle(fontSize: 12, color: Colors.white54),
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
                    child: const Text('Apply & Recalculate Posture', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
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
        color: const Color(0xFF0B0F19),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.white38)),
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

  Color _getRiskColor(double score) {
    if (score < 30) return const Color(0xFF10B981);
    if (score < 65) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildNavDrawer(),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          tooltip: 'Navigation Menu',
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.shield, color: Color(0xFF38BDF8), size: 20),
            SizedBox(width: 8),
            Text('CYBERSHIELD', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.5, fontSize: 16)),
          ],
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF161E2E),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white70),
            tooltip: 'Scan History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.tune, color: Colors.white70),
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
                  color: Colors.red.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.redAccent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 12),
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
                      _isLoading ? 'Analyzing Posture...' : 'Run Security Scan',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 4,
                      shadowColor: const Color(0xFF2563EB).withOpacity(0.4),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF161E2E),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: IconButton(
                    padding: const EdgeInsets.all(14),
                    icon: const Icon(Icons.tune, color: Color(0xFF38BDF8)),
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
    final double score = _assessment?.riskScore ?? 0.0;
    final String level = _assessment?.riskLevel ?? 'UNAUDITED';
    final Color riskColor = _assessment != null ? _getRiskColor(score) : Colors.white38;

    return Drawer(
      backgroundColor: const Color(0xFF0D131F),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFF161E2E),
                border: Border(bottom: BorderSide(color: Colors.white10)),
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
                          color: const Color(0xFF38BDF8).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.security, color: Color(0xFF38BDF8), size: 26),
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
                  const Text('CYBERSHIELD AGENT', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                  const SizedBox(height: 4),
                  Text(
                    _assessment != null ? 'Last score: ${score.toStringAsFixed(1)} / 100' : 'No scans performed this session',
                    style: const TextStyle(fontSize: 11, color: Colors.white54),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text('DEDICATED MODULES', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white38, letterSpacing: 1.2)),
                  ),
                  _buildDrawerActionTile(
                    icon: Icons.apps_outage,
                    title: 'Apps & Permissions Audit',
                    subtitle: 'SMS bundles & surveillance permissions',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (context) => AppAuditScreen(telemetry: _lastTelemetry)));
                    },
                  ),
                  _buildDrawerActionTile(
                    icon: Icons.memory,
                    title: 'Kernel & System Integrity',
                    subtitle: 'Root checks, Keystore & DNS interfaces',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (context) => KernelIntegrityScreen(telemetry: _lastTelemetry)));
                    },
                  ),
                  _buildDrawerActionTile(
                    icon: Icons.hub_outlined,
                    title: 'Awareness Attack Simulator',
                    subtitle: 'Adversary exploit paths & mitigations',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (context) => SimulationScreen(scenarios: _assessment?.scenarios ?? [])));
                    },
                  ),

                  const Divider(height: 24, color: Colors.white10),

                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text('SECURITY OPERATIONS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white38, letterSpacing: 1.2)),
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
                    title: 'Threat & Hygiene Simulator',
                    subtitle: 'Simulate credential & MFA attack models',
                    onTap: () {
                      Navigator.pop(context);
                      _showPostureConfigModal();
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
      title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 10, color: Colors.white38)),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  Widget _buildEmptyStateCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF161E2E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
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
          const Text(
            'Posture Scan Pending',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Run a security scan to build your live risk posture across all device vectors.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.white54, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildModernGaugeCard(RiskAssessment assessment) {
    final riskColor = _getRiskColor(assessment.riskScore);
    final scoreNorm = (assessment.riskScore / 100).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF161E2E),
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
              const Text(
                'EXPOSURE INDEX',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white54, letterSpacing: 1.2),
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
                  backgroundColor: Colors.white10,
                  valueColor: AlwaysStoppedAnimation<Color>(riskColor),
                  strokeCap: StrokeCap.round,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    assessment.riskScore.toStringAsFixed(1),
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: riskColor),
                  ),
                  const Text('OUT OF 100', style: TextStyle(fontSize: 9, color: Colors.white38, fontWeight: FontWeight.bold)),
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
                    'Compound Vulnerability Penalty: +${assessment.compoundPenalty} pts',
                    style: const TextStyle(color: Colors.orangeAccent, fontSize: 11, fontWeight: FontWeight.bold),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Telemetry Vectors',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildMetricTile('Device Health', breakdown.device, Icons.phone_android)),
            const SizedBox(width: 12),
            Expanded(child: _buildMetricTile('App Permissions', breakdown.permissions, Icons.apps_outage)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildMetricTile('Network Security', breakdown.network, Icons.wifi_protected_setup)),
            const SizedBox(width: 12),
            Expanded(child: _buildMetricTile('Account Hygiene', breakdown.hygiene, Icons.fingerprint)),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricTile(String title, double score, IconData icon) {
    final color = _getRiskColor(score);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161E2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 18, color: const Color(0xFF38BDF8)),
              Text(
                '${score.toInt()}%',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: score / 100,
              backgroundColor: Colors.white10,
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
        const Text('Security Modules', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 12),
        _buildHubCard(
          icon: Icons.apps_outage,
          title: 'Apps & Permissions Audit',
          subtitle: '$trojans SMS Interception • $stalker Surveillance profiles',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => AppAuditScreen(telemetry: _lastTelemetry))),
        ),
        const SizedBox(height: 10),
        _buildHubCard(
          icon: Icons.memory,
          title: 'Kernel & System Integrity',
          subtitle: 'Linux root checks, Hardware keystore lock & DNS interfaces',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => KernelIntegrityScreen(telemetry: _lastTelemetry))),
        ),
        const SizedBox(height: 10),
        _buildHubCard(
          icon: Icons.hub_outlined,
          title: 'Awareness Attack Simulator',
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
        color: const Color(0xFF161E2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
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
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.white38)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.white24),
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
        const Text(
          'One-Tap System Remediations',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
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
        color: const Color(0xFF161E2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.2)),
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