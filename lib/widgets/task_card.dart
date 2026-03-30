import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';
import '../screens/task_form_screen.dart';

class TaskCard extends StatelessWidget {
  final TaskModel task;
  final String searchQuery;
  final int index;

  const TaskCard({Key? key, required this.task, required this.index, this.searchQuery = ''}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final isBlocked = provider.isTaskBlocked(task.id);
    
    List<TextSpan> titleSpans = [];
    if (searchQuery.isNotEmpty && task.title.toLowerCase().contains(searchQuery.toLowerCase())) {
      final startIndex = task.title.toLowerCase().indexOf(searchQuery.toLowerCase());
      final endIndex = startIndex + searchQuery.length;
      
      titleSpans.add(TextSpan(text: task.title.substring(0, startIndex), style: const TextStyle(color: Color(0xFF1E293B))));
      titleSpans.add(TextSpan(
        text: task.title.substring(startIndex, endIndex),
        style: const TextStyle(backgroundColor: Color(0xFFFFE082), color: Colors.black, fontWeight: FontWeight.bold),
      ));
      titleSpans.add(TextSpan(text: task.title.substring(endIndex), style: const TextStyle(color: Color(0xFF1E293B))));
    } else {
      titleSpans.add(TextSpan(text: task.title, style: const TextStyle(color: Color(0xFF1E293B))));
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isBlocked ? const Color(0xFFE2E8F0) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isBlocked ? [] : [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 24,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isBlocked 
              ? null 
              : () => showDialog(
                    context: context,
                    builder: (_) => Dialog(
                      backgroundColor: Colors.transparent,
                      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 500, maxHeight: 800),
                          child: TaskFormScreen(task: task),
                        ),
                      ),
                    ),
                  ),
          borderRadius: BorderRadius.circular(20),
          child: Opacity(
            opacity: isBlocked ? 0.45 : 1.0,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  ReorderableDragStartListener(
                    index: index,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.grab,
                      child: Icon(Icons.drag_indicator, color: Colors.grey.shade400, size: 28),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 17, 
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Plus Jakarta Sans',
                              decoration: isBlocked ? TextDecoration.lineThrough : null,
                            ),
                            children: titleSpans,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          task.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 13, height: 1.4),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Icon(Icons.calendar_month_outlined, size: 14, color: Colors.grey.shade500),
                            const SizedBox(width: 6),
                            Text(
                              DateFormat.yMMMd().format(task.dueDate),
                              style: const TextStyle(color: Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(width: 16),
                            PopupMenuButton<TaskStatus>(
                              initialValue: task.status,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              onSelected: (newStatus) {
                                if (newStatus != task.status && !isBlocked) {
                                    provider.updateTask(task.copyWith(status: newStatus));
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(value: TaskStatus.todo, child: Text('To-Do', style: TextStyle(fontWeight: FontWeight.w500))),
                                PopupMenuItem(value: TaskStatus.inProgress, child: Text('In Progress', style: TextStyle(fontWeight: FontWeight.w500))),
                                PopupMenuItem(value: TaskStatus.done, child: Text('Done', style: TextStyle(fontWeight: FontWeight.w500))),
                              ],
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _getStatusBgColor(task.status),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  _getStatusText(task.status),
                                  style: TextStyle(fontSize: 11, color: _getStatusTextColor(task.status), fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                            if (task.isRecurring) ...[
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(color: Colors.blue.withOpacity(0.08), shape: BoxShape.circle),
                                child: const Icon(Icons.autorenew, size: 16, color: Colors.blueAccent),
                              )
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (isBlocked)
                    const Padding(
                      padding: EdgeInsets.only(left: 12.0),
                      child: Icon(Icons.lock_outline, color: Color(0xFFEF4444), size: 26),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getStatusBgColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo: return const Color(0xFFFFF7ED);
      case TaskStatus.inProgress: return const Color(0xFFEFF6FF);
      case TaskStatus.done: return const Color(0xFFF0FDF4);
    }
  }

  Color _getStatusTextColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo: return const Color(0xFFEA580C);
      case TaskStatus.inProgress: return const Color(0xFF2563EB);
      case TaskStatus.done: return const Color(0xFF16A34A);
    }
  }

  String _getStatusText(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo: return 'To-Do';
      case TaskStatus.inProgress: return 'In Progress';
      case TaskStatus.done: return 'Done';
    }
  }
}
