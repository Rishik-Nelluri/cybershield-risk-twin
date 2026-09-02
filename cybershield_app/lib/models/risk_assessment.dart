// lib/models/risk_assessment.dart

class AttackScenario {
  final String title;
  final String severity;
  final List<String> chain;
  final String mitigation;

  const AttackScenario({
    required this.title,
    required this.severity,
    required this.chain,
    required this.mitigation,
  });

  factory AttackScenario.fromJson(Map<String, dynamic> json) {
    return AttackScenario(
      title: json['title'] as String? ?? 'Exploit Chain',
      severity: json['severity'] as String? ?? 'MEDIUM',
      chain: (json['chain'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      mitigation: json['mitigation'] as String? ?? '',
    );
  }
}

class ScoreBreakdown {
  final double device;
  final double permissions;
  final double network;
  final double hygiene;

  const ScoreBreakdown({
    required this.device,
    required this.permissions,
    required this.network,
    required this.hygiene,
  });

  factory ScoreBreakdown.fromJson(Map<String, dynamic> json) {
    return ScoreBreakdown(
      device: (json['device'] as num?)?.toDouble() ?? 0.0,
      permissions: (json['permissions'] as num?)?.toDouble() ?? 0.0,
      network: (json['network'] as num?)?.toDouble() ?? 0.0,
      hygiene: (json['hygiene'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class RiskAssessment {
  final double riskScore;
  final String riskLevel;
  final ScoreBreakdown breakdown;
  final int compoundPenalty;
  final List<AttackScenario> scenarios;

  double get safetyScore => 100.0 - riskScore;

  const RiskAssessment({
    required this.riskScore,
    required this.riskLevel,
    required this.breakdown,
    required this.compoundPenalty,
    required this.scenarios,
  });

  factory RiskAssessment.fromJson(Map<String, dynamic> json) {
    final simJson = json['simulation'] as Map<String, dynamic>? ?? {};
    final rawScenarios = simJson['scenarios'] as List<dynamic>? ?? [];

    return RiskAssessment(
      riskScore: (json['risk_score'] as num?)?.toDouble() ?? 0.0,
      riskLevel: json['risk_level'] as String? ?? 'UNKNOWN',
      breakdown: ScoreBreakdown.fromJson(
        json['breakdown'] as Map<String, dynamic>? ?? {},
      ),
      compoundPenalty: json['compound_penalty'] as int? ?? 0,
      scenarios: rawScenarios.map((s) => AttackScenario.fromJson(s)).toList(),
    );
  }
}   