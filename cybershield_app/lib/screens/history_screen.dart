// lib/screens/history_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<ScanRecord>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    setState(() {
      _historyFuture = DatabaseService.getRecentScans();
    });
  }

  Color _getRiskColor(BuildContext context, double score) {
    if (score >= 70) return Colors.green;
    if (score >= 40) return Colors.orange;
    return Theme.of(context).colorScheme.error;
  }

  String _formatDate(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return DateFormat('MMM dd, hh:mm a').format(dt);
    } catch (_) {
      return isoString;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Safety History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: theme.cardColor,
        elevation: 0,
        actions: [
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
      body: FutureBuilder<List<ScanRecord>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: theme.colorScheme.primary));
          }

          final records = snapshot.data ?? [];

          if (records.isEmpty) {
            return Center(
              child: Text(
                'No recorded scans yet.\nRun a safety scan on the dashboard.',
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5), fontSize: 13, height: 1.4),
              ),
            );
          }

          // Chronological list for trend line (oldest -> newest)
          final chronological = records.reversed.toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Trend Chart Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SAFETY SCORE TREND',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5), letterSpacing: 1.2),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 110,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: TrendLinePainter(
                          scores: chronological.map((e) => e.score).toList(),
                          theme: theme,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Scan History',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: theme.textTheme.bodyMedium?.color),
              ),
              const SizedBox(height: 12),
              ...records.map((scan) => _buildRecordCard(context, scan)).toList(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRecordCard(BuildContext context, ScanRecord scan) {
    final theme = Theme.of(context);
    final color = _getRiskColor(context, scan.score);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${scan.score.toStringAsFixed(1)} / 100',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  scan.level,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _formatDate(scan.timestamp),
            style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5), fontSize: 11),
          ),
          Divider(height: 20, color: theme.dividerColor),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _subMetric(context, 'Device', '${scan.deviceScore.toInt()}'),
              _subMetric(context, 'Permissions', '${scan.permScore.toInt()}'),
              _subMetric(context, 'Network', '${scan.netScore.toInt()}'),
              _subMetric(context, 'Hygiene', '${scan.hygieneScore.toInt()}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _subMetric(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(label, style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5), fontSize: 10)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(color: theme.textTheme.bodyMedium?.color, fontSize: 11, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

// Custom Painter for Trend Line Visualization
class TrendLinePainter extends CustomPainter {
  final List<double> scores;
  final ThemeData theme;
  TrendLinePainter({required this.scores, required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    if (scores.isEmpty) return;

    final linePaint = Paint()
      ..color = theme.colorScheme.primary
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final pointPaint = Paint()
      ..color = theme.colorScheme.primary
      ..style = PaintingStyle.fill;

    final stepX = scores.length > 1 ? size.width / (scores.length - 1) : 0.0;
    final points = <Offset>[];

    for (int i = 0; i < scores.length; i++) {
      final normScore = scores[i] / 100.0;
      final x = scores.length == 1 ? size.width / 2 : i * stepX;
      final y = size.height - (normScore * (size.height - 20)) - 10;
      points.add(Offset(x, y));
    }

    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(path, linePaint);
    }

    for (final pt in points) {
      canvas.drawCircle(pt, 4.5, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}