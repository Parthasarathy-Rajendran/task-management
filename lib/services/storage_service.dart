import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/task_model.dart';
import '../helpers/database_helper.dart';

class StorageService {
  static const String draftsKey = 'draft_data';

  Map<String, dynamic> _toMap(TaskModel task) {
    return {
      'id': task.id,
      'title': task.title,
      'description': task.description,
      'dueDate': task.dueDate.toIso8601String(),
      'status': task.status.name,
      'blockedById': task.blockedById,
      'isRecurring': task.isRecurring ? 1 : 0,
      'recurrenceInterval': task.recurrenceInterval.name,
      'orderPriority': task.orderPriority,
    };
  }

  Future<void> insertTask(TaskModel task) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('tasks', _toMap(task), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateTask(TaskModel task) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('tasks', _toMap(task), where: 'id = ?', whereArgs: [task.id]);
  }

  Future<void> updateTasksBatch(List<TaskModel> tasksToMerge) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      for (var task in tasksToMerge) {
        await txn.update('tasks', _toMap(task), where: 'id = ?', whereArgs: [task.id]);
      }
    });
  }

  Future<void> deleteTask(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<TaskModel>> loadTasks() async {
    final db = await DatabaseHelper.instance.database;
    
    // Fallback safeguard to strictly ensure table exists in edge cases 
    // where user creates an empty physical .db file which bypasses _createDB
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tasks (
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

    final List<Map<String, dynamic>> maps = await db.query('tasks', orderBy: 'orderPriority ASC');
    
    return List.generate(maps.length, (i) {
      return TaskModel(
        id: maps[i]['id'] as String,
        title: maps[i]['title'] as String,
        description: maps[i]['description'] as String,
        dueDate: DateTime.tryParse(maps[i]['dueDate'] as String) ?? DateTime.now(),
        status: TaskStatus.values.firstWhere(
          (e) => e.name == maps[i]['status'],
          orElse: () => TaskStatus.todo,
        ),
        blockedById: maps[i]['blockedById'] as String?,
        isRecurring: (maps[i]['isRecurring'] as int) == 1,
        recurrenceInterval: RecurrenceInterval.values.firstWhere(
          (e) => e.name == maps[i]['recurrenceInterval'],
          orElse: () => RecurrenceInterval.daily,
        ),
        orderPriority: maps[i]['orderPriority'] as int,
      );
    });
  }

  // Maintains fast EPHEMERAL draft caches locally during typing per conventions
  Future<void> saveDraft(Map<String, dynamic> draftData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(draftsKey, json.encode(draftData));
  }

  Future<Map<String, dynamic>?> loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final draftStr = prefs.getString(draftsKey);
    if (draftStr != null) {
      return json.decode(draftStr);
    }
    return null;
  }

  Future<void> clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(draftsKey);
  }
}
