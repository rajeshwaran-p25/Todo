import 'package:flutter/material.dart';
import '../models/todo.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

class TodoListItem extends StatelessWidget {
  final Todo todo;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isSelected;
  final VoidCallback? onTap;

  const TodoListItem({
    super.key,
    required this.todo,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppConstants.smallPadding),
      elevation: AppConstants.elevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
      ),
      color: isSelected
          ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3)
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
        onTap: onTap ?? onToggle,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.defaultPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title and completion checkbox
              Row(
                children: [
                  // Priority indicator
                  Container(
                    width: 4,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _getPriorityColor(context, todo.priority),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: AppConstants.smallPadding),
                  Checkbox(
                    value: todo.isCompleted,
                    onChanged: (_) => onToggle(),
                    activeColor: AppColors.completedColor,
                  ),
                  Expanded(
                    child: Text(
                      todo.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        decoration: todo.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        color: todo.isCompleted
                            ? Theme.of(context).colorScheme.outline
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  // Action buttons
                  _buildActionButtons(context),
                ],
              ),

              // Description
              if (todo.description != null && todo.description!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(
                    left: 48.0, // Align with title (checkbox + padding)
                    top: AppConstants.smallPadding,
                  ),
                  child: Text(
                    todo.description!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

              // Metadata row (created time, due date, reminder)
              Padding(
                padding: const EdgeInsets.only(
                  left: 48.0, // Align with title
                  top: AppConstants.smallPadding,
                ),
                child: Row(
                  children: [
                    // Created time
                    Icon(
                      Icons.access_time,
                      size: 16,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      DateTimeHelpers.getRelativeTime(todo.createdAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),

                    // Due date
                    if (todo.dueDate != null) ...[
                      const SizedBox(width: AppConstants.defaultPadding),
                      Icon(
                        Icons.event,
                        size: 16,
                        color: DateTimeHelpers.isOverdue(todo.dueDate!)
                            ? AppColors.error
                            : AppColors.pendingColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        DateTimeHelpers.getTimeUntil(todo.dueDate!),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: DateTimeHelpers.isOverdue(todo.dueDate!)
                              ? AppColors.error
                              : AppColors.pendingColor,
                        ),
                      ),
                    ],

                    // Reminder indicator
                    if (todo.reminderEnabled) ...[
                      const SizedBox(width: AppConstants.defaultPadding),
                      Icon(
                        Icons.notifications_active,
                        size: 16,
                        color: AppColors.reminderColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        StringHelpers.formatReminderInterval(todo.reminderIntervalMinutes),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.reminderColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Categories and tags
              if (todo.categories.isNotEmpty || todo.tags.isNotEmpty) ...[
                const SizedBox(height: AppConstants.smallPadding),
                Padding(
                  padding: const EdgeInsets.only(left: 60), // Align with title
                  child: Wrap(
                    spacing: AppConstants.smallPadding,
                    runSpacing: AppConstants.smallPadding,
                    children: [
                      ...todo.categories.map((category) => Chip(
                        label: Text(
                          category,
                          style: const TextStyle(fontSize: 12),
                        ),
                        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                        labelStyle: TextStyle(
                          color: Theme.of(context).colorScheme.onSecondaryContainer,
                        ),
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      )),
                      ...todo.tags.map((tag) => Chip(
                        label: Text(
                          tag,
                          style: const TextStyle(fontSize: 12),
                        ),
                        backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
                        labelStyle: TextStyle(
                          color: Theme.of(context).colorScheme.onTertiaryContainer,
                        ),
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      )),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _getPriorityColor(BuildContext context, TodoPriority priority) {
    switch (priority) {
      case TodoPriority.high:
        return AppColors.error;
      case TodoPriority.medium:
        return AppColors.pendingColor;
      case TodoPriority.low:
        return Theme.of(context).colorScheme.outline.withOpacity(0.5);
    }
  }

  Widget _buildActionButtons(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Edit button
        IconButton(
          icon: const Icon(Icons.edit),
          tooltip: AppStrings.editTodo,
          onPressed: onEdit,
          color: Theme.of(context).colorScheme.primary,
        ),

        // Delete button
        IconButton(
          icon: const Icon(Icons.delete),
          tooltip: AppStrings.deleteTodo,
          onPressed: onDelete,
          color: AppColors.error,
        ),
      ],
    );
  }
}
