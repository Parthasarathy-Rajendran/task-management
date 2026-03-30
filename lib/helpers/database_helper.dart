import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as p;

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('task_management');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    // Allows Windows filesystem to accept SQLite queries natively
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    // Connects exactly to "database/task_management" as requested
    final dbPath = p.join(Directory.current.path, 'database', fileName);

    final dir = Directory(p.join(Directory.current.path, 'database'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    return await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: _createDB,
      ),
    );
  }

  // 1. Exact Table Name: 'tasks'
  // 2. Exact Columns & Types: Defined natively for SQLite syntax mappings
  // 3. Primary Key: UUID Strings passed uniquely from front-end ('id TEXT PRIMARY KEY')
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        dueDate TEXT NOT NULL,
        status TEXT NOT NULL,
        blockedById TEXT,
        isRecurring INTEGER NOT NULL,
        recurrenceInterval TEXT NOT NULL,
        orderPriority INTEGER NOT NULL
      )
    ''');
  }

  // CREATE - Insert a new task
  Future<void> insertTask(Map<String, dynamic> task) async {
    final db = await database;
    await db.insert(
      'tasks',
      task,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // READ ALL - Get all tasks
  Future<List<Map<String, dynamic>>> getAllTasks() async {
    final db = await database;
    return await db.query('tasks', orderBy: 'orderPriority ASC');
  }

  // READ ONE - Get a single task by id
  Future<Map<String, dynamic>?> getTaskById(String id) async {
    final db = await database;
    final results = await db.query(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  // UPDATE - Update an existing task
  Future<void> updateTask(Map<String, dynamic> task) async {
    final db = await database;
    await db.update(
      'tasks',
      task,
      where: 'id = ?',
      whereArgs: [task['id']],
    );
  }

  // DELETE - Delete a task by id
  Future<void> deleteTask(String id) async {
    final db = await database;
    await db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // DELETE ALL - Clear all tasks
  Future<void> deleteAllTasks() async {
    final db = await database;
    await db.delete('tasks');
  }
}