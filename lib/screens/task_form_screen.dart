import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';
import '../services/storage_service.dart';

class TaskFormScreen extends StatefulWidget {
  final TaskModel? task;
  const TaskFormScreen({Key? key, this.task}) : super(key: key);

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  
  DateTime _dueDate = DateTime.now();
  TaskStatus _status = TaskStatus.todo;
  String? _blockedById;
  bool _isRecurring = false;
  RecurrenceInterval _interval = RecurrenceInterval.daily;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.task != null) {
      _titleController.text = widget.task!.title;
      _descController.text = widget.task!.description;
      _dueDate = widget.task!.dueDate;
      _status = widget.task!.status;
      _blockedById = widget.task!.blockedById;
      _isRecurring = widget.task!.isRecurring;
      _interval = widget.task!.recurrenceInterval;
    } else {
      _loadDraft();
    }

    _titleController.addListener(_saveDraft);
    _descController.addListener(_saveDraft);
  }

  Future<void> _loadDraft() async {
    final storage = StorageService();
    final draft = await storage.loadDraft();
    if (draft != null) {
      setState(() {
        _titleController.text = draft['title'] ?? '';
        _descController.text = draft['description'] ?? '';
        _status = TaskStatus.values.firstWhere((e) => e.name == draft['status'], orElse: () => TaskStatus.todo);
        final dateStr = draft['dueDate'];
        if (dateStr != null) _dueDate = DateTime.tryParse(dateStr) ?? DateTime.now();
      });
    }
  }

  Future<void> _saveDraft() async {
    if (widget.task == null && !_isSaving) {
      final storage = StorageService();
      await storage.saveDraft({
        'title': _titleController.text,
        'description': _descController.text,
        'status': _status.name,
        'dueDate': _dueDate.toIso8601String(),
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _saveTask() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    setState(() => _isSaving = true);

    final provider = context.read<TaskProvider>();

    final newTask = TaskModel(
      id: widget.task?.id ?? const Uuid().v4(),
      title: _titleController.text,
      description: _descController.text,
      dueDate: _dueDate,
      status: _status,
      blockedById: _blockedById,
      isRecurring: _isRecurring,
      recurrenceInterval: _interval,
      orderPriority: widget.task?.orderPriority ?? 0,
    );

    if (widget.task == null) {
      await provider.addTask(newTask);
    } else {
      await provider.updateTask(newTask);
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final allTasks = provider.allTasks.where((t) => t.id != widget.task?.id).toList();

    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: Text(widget.task == null ? 'Create Task' : 'Edit Task', style: const TextStyle(fontSize: 22)),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              if (!_isSaving) Navigator.pop(context);
            },
          ),
          actions: [
            if (widget.task != null && !_isSaving)
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
                onPressed: () async {
                  await provider.deleteTask(widget.task!.id);
                  if (mounted) Navigator.pop(context);
                },
              )
          ],
        ),
        body: _isSaving
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Color(0xFF3B82F6)),
                    const SizedBox(height: 24),
                    Text('Saving your task...', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                  ],
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _titleController,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                        decoration: _inputDecoration('Task Title'),
                        validator: (v) => v!.isEmpty ? 'Please enter a title' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _descController,
                        style: const TextStyle(fontSize: 15),
                        decoration: _inputDecoration('Description'),
                        maxLines: 4,
                        validator: (v) => v!.isEmpty ? 'Please enter a description' : null,
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                        title: const Text('Due Date', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
                        subtitle: Text(DateFormat.yMMMd().format(_dueDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B))),
                        trailing: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.calendar_month, color: Color(0xFF3B82F6)),
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        tileColor: const Color(0xFFF8FAFC),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _dueDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: const ColorScheme.light(
                                    primary: Color(0xFF3B82F6),
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (picked != null) {
                            setState(() {
                              _dueDate = picked;
                              _saveDraft();
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<TaskStatus>(
                        value: _status,
                        decoration: _inputDecoration('Status'),
                        icon: const Icon(Icons.keyboard_arrow_down),
                        items: const [
                          DropdownMenuItem(value: TaskStatus.todo, child: Text('To-Do', style: TextStyle(fontWeight: FontWeight.w600))),
                          DropdownMenuItem(value: TaskStatus.inProgress, child: Text('In Progress', style: TextStyle(fontWeight: FontWeight.w600))),
                          DropdownMenuItem(value: TaskStatus.done, child: Text('Done', style: TextStyle(fontWeight: FontWeight.w600))),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _status = val;
                              _saveDraft();
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String?>(
                        value: _blockedById,
                        decoration: _inputDecoration('Blocked By (Optional)'),
                        icon: const Icon(Icons.keyboard_arrow_down),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('None', style: TextStyle(fontWeight: FontWeight.w500, color: Colors.grey))),
                          ...allTasks.map((t) => DropdownMenuItem(value: t.id, child: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w500)))),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _blockedById = val;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Recurring Task', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
                              activeColor: const Color(0xFF3B82F6),
                              value: _isRecurring,
                              onChanged: (val) => setState(() => _isRecurring = val),
                            ),
                            if (_isRecurring) ...[
                              const Divider(height: 1),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<RecurrenceInterval>(
                                value: _interval,
                                decoration: const InputDecoration(border: InputBorder.none),
                                icon: const Icon(Icons.keyboard_arrow_down),
                                items: const [
                                  DropdownMenuItem(value: RecurrenceInterval.daily, child: Text('Daily', style: TextStyle(fontWeight: FontWeight.w600))),
                                  DropdownMenuItem(value: RecurrenceInterval.weekly, child: Text('Weekly', style: TextStyle(fontWeight: FontWeight.w600))),
                                ],
                                onChanged: (val) {
                                  if (val != null) setState(() => _interval = val);
                                },
                              ),
                            ]
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      ElevatedButton(
                        onPressed: _saveTask,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text('Save Task', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
