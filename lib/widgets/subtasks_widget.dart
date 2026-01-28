import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/todo.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';

class SubtasksWidget extends StatefulWidget {
  final Todo parentTodo;

  const SubtasksWidget({super.key, required this.parentTodo});

  @override
  State<SubtasksWidget> createState() => _SubtasksWidgetState();
}

class _SubtasksWidgetState extends State<SubtasksWidget> {
  List<Todo> _subtasks = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSubtasks();
  }

  Future<void> _loadSubtasks() async {
    setState(() => _isLoading = true);
    try {
      final subtasks = await context.read<TodoProvider>().getSubTasks(widget.parentTodo.id);
      if (mounted) {
        setState(() => _subtasks = subtasks);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading subtasks: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = _subtasks.where((t) => t.isCompleted).length;
    final progress = _subtasks.isNotEmpty ? completedCount / _subtasks.length : 0.0;

    return Card(
      margin: const EdgeInsets.all(AppConstants.defaultPadding),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.subdirectory_arrow_right,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: AppConstants.smallPadding),
                Text(
                  'Sub-tasks',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Text(
                  '$completedCount/${_subtasks.length}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppConstants.smallPadding),

            // Progress bar
            if (_subtasks.isNotEmpty) ...[
              LinearProgressIndicator(
                value: progress,
                backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
                valueColor: AlwaysStoppedAnimation<Color>(
                  progress == 1.0 ? Colors.green : Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: AppConstants.smallPadding),
            ],

            // Add subtask button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _addSubtask,
                icon: const Icon(Icons.add),
                label: const Text('Add Sub-task'),
              ),
            ),

            const SizedBox(height: AppConstants.defaultPadding),

            // Subtasks list
            if (_isLoading) ...[
              const Center(child: CircularProgressIndicator()),
            ] else if (_subtasks.isEmpty) ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppConstants.defaultPadding),
                  child: Text('No sub-tasks yet. Add one to break down this task!'),
                ),
              ),
            ] else ...[
              ..._subtasks.map((subtask) => _buildSubtaskItem(subtask)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSubtaskItem(Todo subtask) {
    return Dismissible(
      key: Key(subtask.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppConstants.defaultPadding),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => _deleteSubtask(subtask.id),
      child: Card(
        margin: const EdgeInsets.only(bottom: AppConstants.smallPadding),
        child: ListTile(
          dense: true,
          leading: Checkbox(
            value: subtask.isCompleted,
            onChanged: (value) => _toggleSubtaskCompletion(subtask.id, value ?? false),
          ),
          title: Text(
            subtask.title,
            style: TextStyle(
              decoration: subtask.isCompleted ? TextDecoration.lineThrough : null,
              color: subtask.isCompleted
                  ? Theme.of(context).colorScheme.onSurfaceVariant
                  : Theme.of(context).colorScheme.onSurface,
            ),
          ),
          subtitle: subtask.description != null && subtask.description!.isNotEmpty
              ? Text(
                  subtask.description!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    decoration: subtask.isCompleted ? TextDecoration.lineThrough : null,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                )
              : null,
          trailing: IconButton(
            icon: const Icon(Icons.edit, size: 20),
            onPressed: () => _editSubtask(subtask),
          ),
        ),
      ),
    );
  }

  Future<void> _addSubtask() async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Sub-task'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Sub-task title',
            hintText: 'What needs to be done?',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      try {
        await context.read<TodoProvider>().addSubTask(
          widget.parentTodo.id,
          title: result,
          priority: widget.parentTodo.priority,
          categories: widget.parentTodo.categories,
        );
        await _loadSubtasks();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error adding subtask: $e')),
          );
        }
      }
    }
  }

  Future<void> _editSubtask(Todo subtask) async {
    final controller = TextEditingController(text: subtask.title);
    final descriptionController = TextEditingController(text: subtask.description ?? '');

    final result = await showDialog<Map<String, String>?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Sub-task'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'Sub-task title',
              ),
              autofocus: true,
            ),
            const SizedBox(height: AppConstants.smallPadding),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'Additional details',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop({
              'title': controller.text.trim(),
              'description': descriptionController.text.trim(),
            }),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result['title']?.isNotEmpty == true) {
      try {
        final updatedSubtask = subtask.copyWith(
          title: result['title'],
          description: result['description']?.isNotEmpty == true ? result['description'] : null,
        );
        await context.read<TodoProvider>().updateTodo(updatedSubtask);
        await _loadSubtasks();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating subtask: $e')),
          );
        }
      }
    }
  }

  Future<void> _toggleSubtaskCompletion(String subtaskId, bool isCompleted) async {
    try {
      await context.read<TodoProvider>().toggleTodoCompletion(subtaskId);
      await _loadSubtasks();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating subtask: $e')),
        );
      }
    }
  }

  Future<void> _deleteSubtask(String subtaskId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Sub-task'),
        content: const Text('Are you sure you want to delete this sub-task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await context.read<TodoProvider>().deleteTodo(subtaskId);
        await _loadSubtasks();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting subtask: $e')),
          );
        }
      }
    }
  }
}
