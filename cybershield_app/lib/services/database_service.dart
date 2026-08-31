// lib/services/database_service.dart
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/risk_assessment.dart';

class ScanRecord {
  final int? id;
  final double score;
  final String level;
  final String timestamp;
  final double deviceScore;
  final double permScore;
  final double netScore;
  final double hygieneScore;

  ScanRecord({
    this.id,
    required this.score,
    required this.level,
    required this.timestamp,
    required this.deviceScore,
    required this.permScore,
    required this.netScore,
    required this.hygieneScore,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'score': score,
      'level': level,
      'timestamp': timestamp,
      'device_score': deviceScore,
      'perm_score': permScore,
      'net_score': netScore,
      'hygiene_score': hygieneScore,
    };
  }

  factory ScanRecord.fromMap(Map<String, dynamic> map) {
    return ScanRecord(
      id: map['id'] as int?,
      score: (map['score'] as num).toDouble(),
      level: map['level'] as String,
      timestamp: map['timestamp'] as String,
      deviceScore: (map['device_score'] as num).toDouble(),
      permScore: (map['perm_score'] as num).toDouble(),
      netScore: (map['net_score'] as num).toDouble(),
      hygieneScore: (map['hygiene_score'] as num).toDouble(),
    );
  }
}

class DatabaseService {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  static Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'cybershield_scans.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE scans (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            score REAL NOT NULL,
            level TEXT NOT NULL,
            timestamp TEXT NOT NULL,
            device_score REAL NOT NULL,
            perm_score REAL NOT NULL,
            net_score REAL NOT NULL,
            hygiene_score REAL NOT NULL
          )
        ''');
      },
    );
  }

  static Future<void> insertScan(RiskAssessment assessment) async {
    final db = await database;
    final record = ScanRecord(
      score: assessment.riskScore,
      level: assessment.riskLevel,
      timestamp: DateTime.now().toIso8601String(),
      deviceScore: assessment.breakdown.device,
      permScore: assessment.breakdown.permissions,
      netScore: assessment.breakdown.network,
      hygieneScore: assessment.breakdown.hygiene,
    );

    await db.insert('scans', record.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<ScanRecord>> getRecentScans() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'scans',
      orderBy: 'id DESC',
      limit: 10,
    );

    return List.generate(maps.length, (i) => ScanRecord.fromMap(maps[i]));
  }

  static Future<void> clearHistory() async {
    final db = await database;
    await db.delete('scans');
  }
}