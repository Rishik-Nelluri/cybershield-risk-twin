// lib/screens/simulation_screen.dart
import 'package:flutter/material.dart';
import '../models/risk_assessment.dart';

class SimulationScreen extends StatelessWidget {
  final List<AttackScenario> scenarios;

  const SimulationScreen({super.key, required this.scenarios});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text('Attack Chain Simulator', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: const Color(0xFF161E2E),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'MITRE ATT&CK SIMULATION SEQUENCES',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white54, letterSpacing: 1.2),
          ),
          const SizedBox(height: 6),
          const Text(
            'Deterministic multi-stage adversary exploit chains evaluated against your live hardware and network state.',
            style: TextStyle(fontSize: 12, color: Colors.white38, height: 1.4),
          ),
          const SizedBox(height: 18),
          if (scenarios.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF161E2E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.verified_outlined, color: Color(0xFF10B981), size: 24),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'No active exploit chains detected for current endpoint telemetry.',
                      style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                ],
              ),
            )
          else
            ...scenarios.map((scenario) => _buildScenarioCard(scenario)).toList(),
        ],
      ),
    );
  }

  Widget _buildScenarioCard(AttackScenario scenario) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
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