import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// DatabaseService - Central local SQLite database service
///
/// Implements a lightweight key-value/document store in SQLite to avoid key-value
/// limitations of SharedPreferences for complex/heavy objects (such as cached profiles,
/// posts timeline pages, peers lists, and joined circles lists).
class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'unity_local_cache.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cache_store (
            key TEXT PRIMARY KEY,
            value TEXT,
            updated_at INTEGER
          )
        ''');
      },
    );
  }

  /// Insert or update a JSON object, list, or string
  Future<void> set(String key, dynamic value) async {
    final db = await database;
    final String stringValue = value is String ? value : jsonEncode(value);
    await db.insert(
      'cache_store',
      {
        'key': key,
        'value': stringValue,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Retrieve a JSON object, list, or string. Returns null if not found.
  Future<dynamic> get(String key) async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        'cache_store',
        where: 'key = ?',
        whereArgs: [key],
      );

      if (maps.isEmpty) return null;
      final String val = maps.first['value'] as String;
      try {
        return jsonDecode(val);
      } catch (_) {
        return val;
      }
    } catch (_) {
      return null;
    }
  }

  /// Remove a key from the database
  Future<void> remove(String key) async {
    final db = await database;
    await db.delete(
      'cache_store',
      where: 'key = ?',
      whereArgs: [key],
    );
  }

  /// Remove keys starting with a specific prefix
  Future<void> removeByPrefix(String prefix) async {
    final db = await database;
    await db.delete(
      'cache_store',
      where: 'key LIKE ?',
      whereArgs: ['$prefix%'],
    );
  }

  /// Clear the entire database cache
  Future<void> clear() async {
    final db = await database;
    await db.delete('cache_store');
  }
}
