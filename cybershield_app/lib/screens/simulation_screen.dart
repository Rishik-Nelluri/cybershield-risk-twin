// lib/screens/simulation_screen.dart
import 'package:flutter/material.dart';
import '../models/risk_assessment.dart';

class SimulationScreen extends StatelessWidget {
  final List<AttackScenario> scenarios;

  const SimulationScreen({super.key, required this.scenarios});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Threat Simulator', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: theme.cardColor,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'INTERACTIVE THREAT STORIES',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5), letterSpacing: 1.2),
          ),
          const SizedBox(height: 6),
          Text(
            'See how real-world threats could unfold on your device in plain English.',
            style: TextStyle(fontSize: 12, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.4), height: 1.4),
          ),
          const SizedBox(height: 18),
          if (scenarios.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green.withOpacity(0.3)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.verified_outlined, color: Colors.green, size: 24),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Your device looks secure right now. No obvious threats detected.',
                      style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                ],
              ),
            )
          else
            ...scenarios.map((scenario) => _buildScenarioCard(context, scenario)).toList(),
        ],
      ),
    );
  }

  Widget _buildScenarioCard(BuildContext context, AttackScenario scenario) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.error.withOpacity(0.3)),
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
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: theme.colorScheme.error),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  scenario.severity,
                  style: TextStyle(color: theme.colorScheme.error, fontSize: 9, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('How this might happen:', style: TextStyle(fontSize: 11, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5), fontWeight: FontWeight.bold)),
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
                        color: theme.colorScheme.primary.withOpacity(0.15),
                      ),
                      child: Text('$idx', style: TextStyle(color: theme.colorScheme.primary, fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                    if (!isLast)
                      Container(width: 1.5, height: 16, color: theme.dividerColor),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(step, style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.9), fontSize: 12, height: 1.3)),
                  ),
                ),
              ],
            );
          }),
          Divider(height: 20, color: theme.dividerColor),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.check_circle_outline, size: 16, color: Colors.green),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'How to fix it: ${scenario.mitigation}',
                  style: const TextStyle(fontSize: 11, color: Colors.green, height: 1.3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}