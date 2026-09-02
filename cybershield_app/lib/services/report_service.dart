// lib/services/report_service.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/risk_assessment.dart';

class ReportService {
  static final List<Map<String, String>> mitreMatrix = [
    {
      "techniqueId": "T1430",
      "name": "Location & Sensor Tracking",
      "tactic": "Collection",
      "mitigation": "M1001: Minimize background sensor runtime grants.",
    },
    {
      "techniqueId": "T1582",
      "name": "SMS Interception & OTP Harvest",
      "tactic": "Credential Access",
      "mitigation": "M1006: Enforce FIDO2 / hardware 2FA tokens.",
    },
    {
      "techniqueId": "T1557",
      "name": "Adversary-in-the-Middle (DNS/ARP)",
      "tactic": "Credential Access",
      "mitigation": "M1004: Force encrypted Private DNS (DoH/DoT).",
    },
    {
      "techniqueId": "T1404",
      "name": "Kernel Sandbox Breach (Root)",
      "tactic": "Privilege Escalation",
      "mitigation": "M1009: Hardware Keystore Attestation & OEM Lock.",
    },
    {
      "techniqueId": "T1046",
      "name": "Network Service Discovery",
      "tactic": "Discovery",
      "mitigation": "M1010: Restrict ADB over TCP (Port 5555) on LAN.",
    },
  ];

  static String generateJsonReport(RiskAssessment assessment, Map<String, dynamic> telemetry) {
    final Map<String, dynamic> report = {
      "metadata": {
        "report_type": "CyberShield Endpoint Posture Audit",
        "generated_at": DateTime.now().toIso8601String(),
        "engine_version": "1.0.0-PROD",
        "compliance_standard": "Local Endpoint Zero-Trust Audit",
      },
      "executive_summary": {
        "safety_score": 100 - assessment.riskScore,
        "safety_level": assessment.riskLevel,
        "compound_penalty": assessment.compoundPenalty,
        "breakdown": {
          "device_health": assessment.breakdown.device,
          "app_permissions": assessment.breakdown.permissions,
          "network_security": assessment.breakdown.network,
          "account_hygiene": assessment.breakdown.hygiene,
        },
      },
      "kernel_and_hardware_telemetry": {
        "is_rooted": telemetry["is_rooted"] ?? false,
        "screen_lock_secure": telemetry["screen_lock_enabled"] ?? true,
        "developer_options_active": telemetry["developer_options_enabled"] ?? false,
        "active_dns_resolvers": telemetry["dns_servers"] ?? [],
        "wifi_security": telemetry["wifi_security_type"] ?? "UNKNOWN",
        "is_captive_portal": telemetry["is_captive_portal"] ?? false,
      },
      "threat_combinatorics": {
        "dangerous_permissions_count": telemetry["dangerous_permissions_count"] ?? 0,
        "trojan_risk_count": telemetry["trojan_risk_count"] ?? 0,
        "flagged_trojan_apps": telemetry["flagged_trojan_apps"] ?? [],
        "stalkerware_risk_count": telemetry["stalkerware_risk_count"] ?? 0,
        "flagged_stalker_apps": telemetry["flagged_stalker_apps"] ?? [],
      },
      "mitre_att_ck_mapping": mitreMatrix,
      "simulated_attack_scenarios": assessment.scenarios.map((s) => {
        "title": s.title,
        "severity": s.severity,
        "exploit_chain": s.chain,
        "recommended_mitigation": s.mitigation,
      }).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(report);
  }

  static Future<Uint8List> buildPdfDocument(RiskAssessment assessment, Map<String, dynamic> telemetry) async {
    final pdf = pw.Document();

    final bool isRooted = telemetry["is_rooted"] ?? false;
    final bool screenLock = telemetry["screen_lock_enabled"] ?? true;
    final bool devOptions = telemetry["developer_options_enabled"] ?? false;
    final int trojans = telemetry["trojan_risk_count"] ?? 0;
    final int stalkers = telemetry["stalkerware_risk_count"] ?? 0;
    final List<dynamic> dnsList = telemetry["dns_servers"] as List<dynamic>? ?? [];

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#0f172a'),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('CYBERSHIELD AUDIT REPORT', style: pw.TextStyle(color: PdfColors.white, fontSize: 18, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text('Local Zero-Trust Endpoint Security Assessment', style: const pw.TextStyle(color: PdfColors.cyanAccent, fontSize: 10)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('SAFETY SCORE', style: pw.TextStyle(color: PdfColor.fromHex('#94a3b8'), fontSize: 8)),
                    pw.Text('${(100 - assessment.riskScore).toStringAsFixed(1)} / 100', style: pw.TextStyle(color: PdfColors.white, fontSize: 16, fontWeight: pw.FontWeight.bold)),
                    pw.Text(assessment.riskLevel, style: pw.TextStyle(color: assessment.riskScore > 50 ? PdfColors.redAccent : PdfColors.greenAccent, fontSize: 10, fontWeight: pw.FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Date Generated: ${DateTime.now().toString().substring(0, 19)}', style: pw.TextStyle(color: PdfColor.fromHex('#475569'), fontSize: 9)),
              pw.Text('Engine: CyberShield On-Device v1.0.0', style: pw.TextStyle(color: PdfColor.fromHex('#475569'), fontSize: 9)),
            ],
          ),
          pw.Divider(color: PdfColor.fromHex('#cbd5e1'), height: 16),

          pw.Text('POSTURE VECTOR ANALYSIS', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1e293b'))),
          pw.SizedBox(height: 6),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColor.fromHex('#cbd5e1')),
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColor.fromHex('#f1f5f9')),
                children: [
                  pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Vector Category', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5))),
                  pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Safety Metric', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5))),
                  pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Status Verdict', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5))),
                ],
              ),
              _buildTableRow('Device Health & Kernel', '${(100 - assessment.breakdown.device).toInt()}%', isRooted ? 'Critical (Root Detected)' : 'Secure'),
              _buildTableRow('Application Permissions', '${(100 - assessment.breakdown.permissions).toInt()}%', '$trojans SMS Interception / $stalkers Surveillance'),
              _buildTableRow('Network & Resolver', '${(100 - assessment.breakdown.network).toInt()}%', dnsList.isNotEmpty ? 'DNS: ${dnsList.first}' : 'Default Gateway'),
              _buildTableRow('Credential & Hygiene', '${(100 - assessment.breakdown.hygiene).toInt()}%', 'Heuristic Attack Simulator'),
            ],
          ),
          pw.SizedBox(height: 14),

          pw.Text('MITRE ATT&CK MOBILE DEFENSE MATRIX', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1e293b'))),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ["Technique ID", "Name", "Tactic", "Prescribed Defense"],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8),
            headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#1e3a8a')),
            data: mitreMatrix.map((m) => [m["techniqueId"]!, m["name"]!, m["tactic"]!, m["mitigation"]!]).toList(),
            cellStyle: const pw.TextStyle(fontSize: 7.5),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding: const pw.EdgeInsets.all(4),
          ),
          pw.SizedBox(height: 14),

          pw.Text('KERNEL & HARDWARE TELEMETRY', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1e293b'))),
          pw.SizedBox(height: 4),
          pw.Bullet(text: 'Linux Root Privilege: ${isRooted ? "COMPROMISED (su binary detected)" : "ENFORCING / CLEAN"}', style: const pw.TextStyle(fontSize: 8.5)),
          pw.Bullet(text: 'Hardware Screen Encryption: ${screenLock ? "SECURE (FBE Keystore Active)" : "VULNERABLE (No Lock Set)"}', style: const pw.TextStyle(fontSize: 8.5)),
          pw.Bullet(text: 'Android Debug Bridge (ADB): ${devOptions ? "ACTIVE (Exposed Debug Port)" : "DISABLED (Hardened)"}', style: const pw.TextStyle(fontSize: 8.5)),
          pw.Bullet(text: 'Active DNS Resolvers: ${dnsList.isNotEmpty ? dnsList.join(', ') : "Local Gateway"}', style: const pw.TextStyle(fontSize: 8.5)),
          pw.SizedBox(height: 14),

          pw.Text('MITRE ATT&CK SIMULATION CHAINS', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1e293b'))),
          pw.SizedBox(height: 6),
          if (assessment.scenarios.isEmpty)
            pw.Text('No critical multi-stage attack scenarios discovered for this endpoint posture.', style: const pw.TextStyle(color: PdfColors.green700, fontSize: 9))
          else
            ...assessment.scenarios.map((s) => pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 8),
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColor.fromHex('#cbd5e1')),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(s.title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9.5, color: PdfColor.fromHex('#0f172a'))),
                      pw.Text(s.severity, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5, color: PdfColors.redAccent)),
                    ],
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text('Exploit Sequence: ${s.chain.join("  ->  ")}', style: pw.TextStyle(fontSize: 7.5, color: PdfColor.fromHex('#475569'))),
                  pw.SizedBox(height: 3),
                  pw.Text('Recommended Remediation: ${s.mitigation}', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: PdfColors.teal700)),
                ],
              ),
            )),

          pw.Divider(color: PdfColor.fromHex('#cbd5e1'), height: 16),
          pw.Center(
            child: pw.Text('Confidential — Generated on-device by CyberShield Security Agent.', style: pw.TextStyle(color: PdfColor.fromHex('#64748b'), fontSize: 7.5)),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.TableRow _buildTableRow(String label, String metric, String status) {
    return pw.TableRow(
      children: [
        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(label, style: const pw.TextStyle(fontSize: 8))),
        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(metric, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(status, style: const pw.TextStyle(fontSize: 8))),
      ],
    );
  }

  static Future<void> exportPdfReport({
    required RiskAssessment assessment,
    required Map<String, dynamic> telemetry,
  }) async {
    final pdfBytes = await buildPdfDocument(assessment, telemetry);
    final filename = 'CyberShield_Audit_${DateTime.now().millisecondsSinceEpoch}.pdf';
    await Printing.sharePdf(bytes: pdfBytes, filename: filename);
  }

  static Future<void> shareJsonReport({
    required RiskAssessment assessment,
    required Map<String, dynamic> telemetry,
  }) async {
    final jsonContent = generateJsonReport(assessment, telemetry);
    final bytes = Uint8List.fromList(utf8.encode(jsonContent));
    final filename = 'CyberShield_Audit_${DateTime.now().millisecondsSinceEpoch}.json';
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }
}