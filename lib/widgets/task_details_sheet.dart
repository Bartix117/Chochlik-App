import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/task.dart';


void showTaskDetailsSheet(
  BuildContext context, {
  required Task task,
  required VoidCallback onUpdated,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => TaskDetailsSheet(task: task, onUpdated: onUpdated),
  );
}

class TaskDetailsSheet extends StatefulWidget {
  final Task task;
  final VoidCallback onUpdated;

  const TaskDetailsSheet({
    super.key,
    required this.task,
    required this.onUpdated,
  });

  @override
  State<TaskDetailsSheet> createState() => _TaskDetailsSheetState();
}

class _TaskDetailsSheetState extends State<TaskDetailsSheet> {
  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final bool hasDescription =
        task.description != null && task.description!.trim().isNotEmpty;
    final String timeLabel = task.startTime != null
        ? '${task.date}  •  ${task.startTime} - ${task.endTime ?? ''}'
        : 'Data: ${task.date} (bez godziny)';

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      task.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F3FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.deepPurple.shade200),
                    ),
                    child: Text(
                      task.category.label,
                      style: const TextStyle(
                        color: Colors.deepPurple,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                timeLabel,
                style: const TextStyle(
                  color: Colors.deepPurple,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Opis',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F3FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  hasDescription ? task.description! : 'Brak opisu zadania.',
                  style: TextStyle(
                    color: hasDescription ? Colors.black87 : Colors.black45,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Podzadania (${task.subtasks.where((s) => s.isDone).length}/${task.subtasks.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 6),
              if (task.subtasks.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Brak podzadań.',
                    style: TextStyle(color: Colors.black45),
                  ),
                )
              else
                ...task.subtasks.map((subtask) {
                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    dense: true,
                    value: subtask.isDone,
                    title: Text(
                      subtask.title,
                      style: TextStyle(
                        decoration:
                            subtask.isDone ? TextDecoration.lineThrough : null,
                        color: subtask.isDone ? Colors.grey : Colors.black87,
                      ),
                    ),
                    onChanged: (value) async {
                      setState(() {
                        subtask.isDone = value ?? false;
                      });
                      
                      await DatabaseHelper.instance.updateTask(task);
                      widget.onUpdated();
                    },
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}