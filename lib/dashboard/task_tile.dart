import 'package:flutter/material.dart';

import 'task_model.dart';

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
  });

  final TaskModel task;
  final ValueChanged<bool?> onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Row(
          children: [
            Container(
              width: 4,
              height: 60,
              color: task.isCompleted
                  ? colorScheme.primary.withOpacity(0.8)
                  : colorScheme.primary.withOpacity(0.4),
            ),
            Expanded(
              child: ListTile(
                leading: Checkbox(value: task.isCompleted, onChanged: onToggle),
                title: Text(
                  task.title,
                  style: (task.isCompleted
                          ? textTheme.bodyLarge?.copyWith(
                              decoration: TextDecoration.lineThrough,
                              color:
                                  textTheme.bodyLarge?.color?.withOpacity(0.65),
                            )
                          : textTheme.bodyLarge)
                      ?.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  task.isCompleted ? 'Completed' : 'Tap to edit or hold to drag',
                  style: textTheme.bodySmall
                      ?.copyWith(color: Colors.white70, height: 1.2),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

