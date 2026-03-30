import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/task_model.dart';
import '../services/storage_service.dart';

class TaskProvider extends ChangeNotifier {
  final StorageService _storageService;
  List<TaskModel> _tasks = [];
  bool _isLoading = false;
  String _searchQuery = '';
  TaskStatus? _filterStatus;

  TaskProvider(this._storageService);

  List<TaskModel> get tasks {
    var filtered = _tasks.where((task) {
      final matchesFilter = _filterStatus == null || task.status == _filterStatus;
      return matchesFilter;
    }).toList();

    filtered.sort((a, b) => a.orderPriority.compareTo(b.orderPriority));
    return filtered;
  }

  List<TaskModel> get allTasks => _tasks;

  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  TaskStatus? get filterStatus => _filterStatus;

  Future<void> loadTasks() async {
    _tasks = await _storageService.loadTasks();
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> performDebouncedApiSearch(String query) async {
    if (kDebugMode) {
      print("Debounced API Call executed for query: '\$query'");
    }
  }

  void setFilterStatus(TaskStatus? status) {
    _filterStatus = status;
    notifyListeners();
  }

  Future<void> addTask(TaskModel task) async {
    _isLoading = true;
    notifyListeners();

    await Future.delayed(const Duration(seconds: 2));

    final newPriority = _tasks.isEmpty ? 0 : _tasks.map((e) => e.orderPriority).reduce((a, b) => a > b ? a : b) + 1;
    final newTask = task.copyWith(orderPriority: newPriority);
    
    _tasks.add(newTask);
    await _storageService.insertTask(newTask);

    await _storageService.clearDraft();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateTask(TaskModel updatedTask) async {
    _isLoading = true;
    notifyListeners();

    await Future.delayed(const Duration(seconds: 2));

    final index = _tasks.indexWhere((t) => t.id == updatedTask.id);
    if (index != -1) {
      final oldTask = _tasks[index];
      _tasks[index] = updatedTask;
      await _storageService.updateTask(updatedTask);

      if (oldTask.status != TaskStatus.done && updatedTask.status == TaskStatus.done && updatedTask.isRecurring) {
        final nextDate = updatedTask.recurrenceInterval == RecurrenceInterval.daily 
            ? updatedTask.dueDate.add(const Duration(days: 1)) 
            : updatedTask.dueDate.add(const Duration(days: 7));
            
        final newPriority = _tasks.isEmpty ? 0 : _tasks.map((e) => e.orderPriority).reduce((a, b) => a > b ? a : b) + 1;

        final duplicateTask = TaskModel(
          id: const Uuid().v4(),
          title: updatedTask.title,
          description: updatedTask.description,
          dueDate: nextDate,
          status: TaskStatus.todo,
          blockedById: updatedTask.blockedById,
          isRecurring: true,
          recurrenceInterval: updatedTask.recurrenceInterval,
          orderPriority: newPriority,
        );
        _tasks.add(duplicateTask);
        await _storageService.insertTask(duplicateTask);
      }
    }

    await _storageService.clearDraft();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    _tasks.removeWhere((t) => t.id == id);
    await _storageService.deleteTask(id);

    List<TaskModel> updatedRefs = [];
    for (int i = 0; i < _tasks.length; i++) {
      if (_tasks[i].blockedById == id) {
        _tasks[i] = _tasks[i].copyWithBlockedById(null);
        updatedRefs.add(_tasks[i]);
      }
    }
    if (updatedRefs.isNotEmpty) {
      await _storageService.updateTasksBatch(updatedRefs);
    }
    notifyListeners();
  }

  Future<void> reorderTasks(int oldIndex, int newIndex) async {
    final currentTasks = tasks; 
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    
    final item = currentTasks.removeAt(oldIndex);
    currentTasks.insert(newIndex, item);

    List<TaskModel> updatedPriorities = [];
    for (int i = 0; i < currentTasks.length; i++) {
       final taskIndex = _tasks.indexWhere((t) => t.id == currentTasks[i].id);
       if(taskIndex != -1){
           _tasks[taskIndex] = _tasks[taskIndex].copyWith(orderPriority: i);
           updatedPriorities.add(_tasks[taskIndex]);
       }
    }

    notifyListeners();
    await _storageService.updateTasksBatch(updatedPriorities);
  }

  bool isTaskBlocked(String taskId) {
    final taskIterable = _tasks.where((t) => t.id == taskId);
    if (taskIterable.isEmpty) return false;
    final task = taskIterable.first;
    
    if (task.blockedById == null) return false;

    final blockingTaskIterable = _tasks.where((t) => t.id == task.blockedById);
    if (blockingTaskIterable.isNotEmpty) {
      final blockingTask = blockingTaskIterable.first;
      if (blockingTask.status != TaskStatus.done) {
        return true;
      }
    }
    return false;
  }
}
