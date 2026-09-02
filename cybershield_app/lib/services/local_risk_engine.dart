// lib/services/local_risk_engine.dart
import '../models/risk_assessment.dart';

class LocalRiskEngine {
  static RiskAssessment assessRisk(
    Map<String, dynamic> telemetry, {
    Set<String> whitelistedPackages = const {},
  }) {
    // 1. Filter out user-whitelisted applications
    final rawTrojans = (telemetry["flagged_trojan_apps"] as List<dynamic>?) ?? [];
    final rawStalkers = (telemetry["flagged_stalker_apps"] as List<dynamic>?) ?? [];

    final filteredTrojans = rawTrojans.where((app) {
      final pkg = app is Map ? (app["packageName"] ?? "") : "";
      return !whitelistedPackages.contains(pkg);
    }).toList();

    final filteredStalkers = rawStalkers.where((app) {
      final pkg = app is Map ? (app["packageName"] ?? "") : "";
      return !whitelistedPackages.contains(pkg);
    }).toList();

    final int trojanCount = filteredTrojans.length;
    final int stalkerCount = filteredStalkers.length;

    // 2. Device Security Vector (Weight: 30%)
    double deviceScore = 0;
    if (telemetry["is_rooted"] == true) deviceScore += 60;
    if (telemetry["screen_lock_enabled"] == false) deviceScore += 25;
    if (telemetry["developer_options_enabled"] == true) deviceScore += 15;
    deviceScore = deviceScore.clamp(0.0, 100.0);

    // 3. Permission Combinatorics Vector (Weight: 30%) - Normalized Curve
    final int rawDangerousCount = (telemetry["dangerous_permissions_count"] as num?)?.toInt() ?? 0;
    
    // Base permission noise (logarithmic curve: 50 permissions ≈ 20 points, not 75+)
    // 3. Permission Combinatorics Vector (Weight: 30%)
    double permScore = 0.0;
    if (trojanCount > 0 || stalkerCount > 0) {
      // Heuristic threats detected
      double heuristicThreatScore = (trojanCount * 45.0) + (stalkerCount * 35.0);
      double baselineNoise = (rawDangerousCount * 0.2).clamp(0.0, 20.0);
      permScore = (heuristicThreatScore + baselineNoise).clamp(0.0, 100.0);
    } else {
      // Zero active un-whitelisted threat bundles
      permScore = 0.0;
    }

    // 4. Network & DNS Vector (Weight: 25%)
    double networkScore = 0;
    final String wifiType = (telemetry["wifi_security_type"] ?? "WPA2").toString().toUpperCase();
    final bool isCaptive = telemetry["is_captive_portal"] == true;
    final List<dynamic> dnsServers = telemetry["dns_servers"] as List<dynamic>? ?? [];

    if (wifiType == "OPEN") networkScore += 40;
    if (isCaptive) networkScore += 20;

    final bool hasLocalDns = dnsServers.any((dns) =>
        dns.toString().startsWith("192.168.") || dns.toString().startsWith("10."));
    if (hasLocalDns || dnsServers.isEmpty) {
      networkScore += 15;
    }

    if (telemetry["is_vpn_active"] == true) {
      networkScore = (networkScore - 30.0).clamp(0.0, 100.0);
    }
    networkScore = networkScore.clamp(0.0, 100.0);

    // 5. Account Hygiene Vector (Weight: 15%)
    double hygieneScore = 0;
    if (telemetry["two_factor_enabled"] == false) hygieneScore += 35;
    if (telemetry["uses_reused_passwords"] == true) hygieneScore += 25;
    hygieneScore = hygieneScore.clamp(0.0, 100.0);

    // Compound Multipliers (Only applies when UNWHITELISTED threats exist)
    int compoundMultiplier = 0;
    if (wifiType == "OPEN" && telemetry["two_factor_enabled"] == false) {
      compoundMultiplier += 10;
    }
    if (trojanCount > 0 && telemetry["two_factor_enabled"] == false) {
      compoundMultiplier += 15;
    }

    // Weighted Overall Posture Score
    double finalScore = (0.30 * deviceScore) +
        (0.30 * permScore) +
        (0.25 * networkScore) +
        (0.15 * hygieneScore) +
        compoundMultiplier;

    finalScore = double.parse(finalScore.clamp(0.0, 100.0).toStringAsFixed(2));

    String level;
    if (finalScore < 30) {
      level = "LOW";
    } else if (finalScore < 65) {
      level = "MODERATE";
    } else if (finalScore < 85) {
      level = "HIGH";
    } else {
      level = "CRITICAL";
    }

    final breakdown = ScoreBreakdown(
      device: deviceScore,
      permissions: permScore,
      network: networkScore,
      hygiene: hygieneScore,
    );

    final scenarios = _generateAttackSimulation(telemetry, trojanCount, stalkerCount, hasLocalDns);

    return RiskAssessment(
      riskScore: finalScore,
      riskLevel: level,
      breakdown: breakdown,
      compoundPenalty: compoundMultiplier,
      scenarios: scenarios,
    );
  }

  static List<AttackScenario> _generateAttackSimulation(
    Map<String, dynamic> telemetry,
    int trojanCount,
    int stalkerCount,
    bool hasLocalDns,
  ) {
    final List<AttackScenario> scenarios = [];

    if (trojanCount > 0) {
      scenarios.add(const AttackScenario(
        title: "Automated Banking OTP Interception & Transfer",
        severity: "CRITICAL",
        chain: [
          "Third-party app holds simultaneous SMS Read & Internet access",
          "App intercepts incoming banking SMS OTP triggers in background",
          "Payload transmitted silently to remote C2 server",
          "Financial transaction authorized without user awareness",
        ],
        mitigation: "Revoke SMS permissions from non-default messaging apps.",
      ));
    }

    if (stalkerCount > 0) {
      scenarios.add(const AttackScenario(
        title: "Persistent Acoustic & Location Surveillance",
        severity: "HIGH",
        chain: [
          "App registered with RECEIVE_BOOT_COMPLETED for auto-start",
          "Microphone, camera, and fine location polled continuously",
          "Behavioral profile and audio exfiltrated to adversary host",
        ],
        mitigation: "Revoke background location and audio recording permissions.",
      ));
    }

    if (hasLocalDns && telemetry["is_vpn_active"] != true) {
      scenarios.add(const AttackScenario(
        title: "Unencrypted DNS Snooping & ISP Redirection",
        severity: "MEDIUM",
        chain: [
          "DNS queries routed through unencrypted local gateway/ISP resolver",
          "Local network observer logs requested domain names in plaintext",
          "Vulnerable to DNS spoofing / cache poisoning attacks",
        ],
        mitigation: "Enable Private DNS (DNS-over-TLS/DoH) or turn on an encrypted VPN.",
      ));
    }

    if (telemetry["two_factor_enabled"] == false && telemetry["uses_reused_passwords"] == true) {
      scenarios.add(const AttackScenario(
        title: "Credential Stuffing & Account Takeover",
        severity: "HIGH",
        chain: [
          "Third-party breach exposes reused password hash",
          "Automated credential spraying across banking & email portals",
          "Direct authentication without MFA challenge",
          "Full Account Takeover",
        ],
        mitigation: "Enable Multi-Factor Authentication (MFA) via Authenticator app.",
      ));
    }

    return scenarios;
  }
}