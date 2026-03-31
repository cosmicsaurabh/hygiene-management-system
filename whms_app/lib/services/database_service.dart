import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/task.dart';
import '../models/offline_queue_item.dart';

class DatabaseService {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'whms.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE tasks (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            location TEXT NOT NULL,
            type TEXT NOT NULL,
            priority TEXT NOT NULL,
            status TEXT NOT NULL,
            janitorId TEXT NOT NULL,
            notes TEXT DEFAULT '',
            refPhoto TEXT,
            createdAt TEXT NOT NULL,
            deadline TEXT NOT NULL,
            activity TEXT NOT NULL DEFAULT '[]',
            submission TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE offline_queue (
            id TEXT PRIMARY KEY,
            taskId TEXT NOT NULL,
            taskTitle TEXT NOT NULL,
            photoData TEXT,
            voiceNote TEXT,
            queuedAt TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'pending'
          )
        ''');

        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT
          )
        ''');
      },
    );
  }

  // --- Tasks ---

  static Future<List<Task>> getAllTasks() async {
    final db = await database;
    final rows = await db.query('tasks', orderBy: 'createdAt DESC');
    return rows.map((r) => Task.fromMap(r)).toList();
  }

  static Future<Task?> getTask(String id) async {
    final db = await database;
    final rows = await db.query('tasks', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Task.fromMap(rows.first);
  }

  static Future<void> saveTask(Task task) async {
    final db = await database;
    await db.insert('tasks', task.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> deleteTask(String id) async {
    final db = await database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  // --- Offline Queue ---

  static Future<List<OfflineQueueItem>> getOfflineQueue() async {
    final db = await database;
    final rows = await db.query('offline_queue', orderBy: 'queuedAt DESC');
    return rows.map((r) => OfflineQueueItem.fromMap(r)).toList();
  }

  static Future<void> addToQueue(OfflineQueueItem item) async {
    final db = await database;
    await db.insert('offline_queue', item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> updateQueueStatus(String id, QueueStatus status) async {
    final db = await database;
    await db.update('offline_queue', {'status': status.name},
        where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> clearSyncedItems() async {
    final db = await database;
    await db.delete('offline_queue', where: 'status = ?', whereArgs: ['synced']);
  }

  // --- Settings ---

  static Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  static Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
