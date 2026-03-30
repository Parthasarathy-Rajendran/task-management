import 'dart:convert';

enum TaskStatus { todo, inProgress, done }
enum RecurrenceInterval { daily, weekly }

class TaskModel {
  final String id;
  final String title;
  final String description;
  final DateTime dueDate;
  final TaskStatus status;
  final String? blockedById;
  final bool isRecurring;
  final RecurrenceInterval recurrenceInterval;
  final int orderPriority;

  TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.status,
    this.blockedById,
    this.isRecurring = false,
    this.recurrenceInterval = RecurrenceInterval.daily,
    this.orderPriority = 0,
  });

  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    TaskStatus? status,
    bool? isRecurring,
    RecurrenceInterval? recurrenceInterval,
    int? orderPriority,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      blockedById: this.blockedById,
      isRecurring: isRecurring ?? this.isRecurring,
      recurrenceInterval: recurrenceInterval ?? this.recurrenceInterval,
      orderPriority: orderPriority ?? this.orderPriority,
    );
  }

  TaskModel copyWithBlockedById(String? newBlockedById) {
    return TaskModel(
      id: id,
      title: title,
      description: description,
      dueDate: dueDate,
      status: status,
      blockedById: newBlockedById,
      isRecurring: isRecurring,
      recurrenceInterval: recurrenceInterval,
      orderPriority: orderPriority,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'dueDate': dueDate.toIso8601String(),
      'status': status.name,
      'blockedById': blockedById,
      'isRecurring': isRecurring,
      'recurrenceInterval': recurrenceInterval.name,
      'orderPriority': orderPriority,
    };
  }

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      dueDate: DateTime.tryParse(map['dueDate'] ?? '') ?? DateTime.now(),
      status: TaskStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => TaskStatus.todo,
      ),
      blockedById: map['blockedById'],
      isRecurring: map['isRecurring'] == 1 ? true : false,
      recurrenceInterval: RecurrenceInterval.values.firstWhere(
        (e) => e.name == map['recurrenceInterval'],
        orElse: () => RecurrenceInterval.daily,
      ),
      orderPriority: map['orderPriority'] ?? 0,
    );
  }

  String toJson() => json.encode(toMap());

  factory TaskModel.fromJson(String source) => TaskModel.fromMap(json.decode(source));
}
