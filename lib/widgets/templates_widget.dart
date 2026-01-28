import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/todo.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';

class TemplatesWidget extends StatefulWidget {
  const TemplatesWidget({super.key});

  @override
  State<TemplatesWidget> createState() => _TemplatesWidgetState();
}

class _TemplatesWidgetState extends State<TemplatesWidget> {
  List<Todo> _templates = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    setState(() => _isLoading = true);
    try {
      final templates = await context.read<TodoProvider>().getAllTemplates();
      if (mounted) {
        setState(() => _templates = templates);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading templates: $e')),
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
                  Icons.bookmark_border,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: AppConstants.smallPadding),
                Text(
                  'Templates',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh templates',
                  onPressed: _loadTemplates,
                ),
              ],
            ),
            const SizedBox(height: AppConstants.defaultPadding),

            // Predefined templates section
            const Text(
              'Quick Start Templates',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: AppConstants.smallPadding),
            Wrap(
              spacing: AppConstants.smallPadding,
              runSpacing: AppConstants.smallPadding,
              children: _getPredefinedTemplates().map((template) {
                return _buildPredefinedTemplateChip(template);
              }).toList(),
            ),

            const SizedBox(height: AppConstants.defaultPadding),
            const Divider(),

            // Custom templates section
            Row(
              children: [
                const Text(
                  'Your Templates',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _createNewTemplate,
                  icon: const Icon(Icons.add),
                  label: const Text('Create Template'),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.smallPadding),

            if (_isLoading) ...[
              const Center(child: CircularProgressIndicator()),
            ] else if (_templates.isEmpty) ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppConstants.defaultPadding),
                  child: Text('No custom templates yet. Create one from an existing todo!'),
                ),
              ),
            ] else ...[
              ..._templates.map((template) => _buildCustomTemplateCard(template)),
            ],
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getPredefinedTemplates() {
    return [
      {
        'name': 'Meeting',
        'icon': Icons.people,
        'color': Colors.blue,
        'title': 'Team Meeting',
        'description': 'Schedule and prepare for team meetings',
        'priority': TodoPriority.medium,
        'categories': ['Work'],
      },
      {
        'name': 'Task',
        'icon': Icons.task,
        'color': Colors.green,
        'title': 'New Task',
        'description': 'General purpose task',
        'priority': TodoPriority.medium,
        'categories': ['General'],
      },
      {
        'name': 'Shopping',
        'icon': Icons.shopping_cart,
        'color': Colors.orange,
        'title': 'Shopping Item',
        'description': 'Items to purchase',
        'priority': TodoPriority.low,
        'categories': ['Shopping'],
      },
      {
        'name': 'Reminder',
        'icon': Icons.alarm,
        'color': Colors.red,
        'title': 'Reminder',
        'description': 'Important reminder',
        'priority': TodoPriority.high,
        'categories': ['Personal'],
        'reminderEnabled': true,
      },
    ];
  }

  Widget _buildPredefinedTemplateChip(Map<String, dynamic> template) {
    return ActionChip(
      avatar: Icon(
        template['icon'] as IconData,
        color: template['color'] as Color,
        size: 18,
      ),
      label: Text(template['name'] as String),
      onPressed: () => _usePredefinedTemplate(template),
    );
  }

  Widget _buildCustomTemplateCard(Todo template) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppConstants.smallPadding),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            Icons.bookmark,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(template.templateName ?? 'Unnamed Template'),
        subtitle: Text(
          template.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (action) => _handleTemplateAction(template, action),
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'use',
              child: Text('Use Template'),
            ),
            const PopupMenuItem(
              value: 'edit',
              child: Text('Edit Template'),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Text('Delete Template'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _usePredefinedTemplate(Map<String, dynamic> template) async {
    try {
      final todoId = await context.read<TodoProvider>().addTodo(Todo(
        title: template['title'] as String,
        description: template['description'] as String,
        priority: template['priority'] as TodoPriority,
        categories: List<String>.from(template['categories'] as List),
        reminderEnabled: template['reminderEnabled'] ?? false,
      ));

      if (todoId != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Created "${template['title']}" from template')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating todo from template: $e')),
        );
      }
    }
  }

  Future<void> _createNewTemplate() async {
    // This would typically open a dialog to create a new template
    // For now, we'll show a message
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('To create a template, complete a todo and use "Save as Template"')),
    );
  }

  Future<void> _handleTemplateAction(Todo template, String action) async {
    switch (action) {
      case 'use':
        await _useCustomTemplate(template);
        break;
      case 'edit':
        await _editTemplate(template);
        break;
      case 'delete':
        await _deleteTemplate(template);
        break;
    }
  }

  Future<void> _useCustomTemplate(Todo template) async {
    final customTitleController = TextEditingController();
    DateTime? selectedDueDate;

    final result = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Use Template: ${template.templateName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: customTitleController,
              decoration: InputDecoration(
                labelText: 'Custom Title (optional)',
                hintText: template.title,
              ),
            ),
            const SizedBox(height: AppConstants.smallPadding),
            ListTile(
              title: const Text('Due Date (optional)'),
              subtitle: Text(selectedDueDate != null
                  ? '${selectedDueDate!.month}/${selectedDueDate!.day}/${selectedDueDate!.year}'
                  : 'No due date'),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (date != null) {
                  setState(() => selectedDueDate = date);
                }
              },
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
              'customTitle': customTitleController.text.trim(),
              'dueDate': selectedDueDate,
            }),
            child: const Text('Create Todo'),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        final todoId = await context.read<TodoProvider>().createTodoFromTemplate(
          template.id,
          dueDate: result['dueDate'],
          customTitle: result['customTitle'].isNotEmpty ? result['customTitle'] : null,
        );

        if (todoId != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Todo created from template!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error creating todo from template: $e')),
          );
        }
      }
    }
  }

  Future<void> _editTemplate(Todo template) async {
    final nameController = TextEditingController(text: template.templateName);
    final titleController = TextEditingController(text: template.title);
    final descriptionController = TextEditingController(text: template.description ?? '');

    final result = await showDialog<Map<String, String>?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Template'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Template Name',
                hintText: 'Name for this template',
              ),
            ),
            const SizedBox(height: AppConstants.smallPadding),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Default Title',
                hintText: 'Default todo title',
              ),
            ),
            const SizedBox(height: AppConstants.smallPadding),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Default Description',
                hintText: 'Default todo description',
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
              'name': nameController.text.trim(),
              'title': titleController.text.trim(),
              'description': descriptionController.text.trim(),
            }),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result['name']?.isNotEmpty == true && result['title']?.isNotEmpty == true) {
      try {
        final updatedTemplate = template.copyWith(
          templateName: result['name'],
          title: result['title'],
          description: result['description']?.isNotEmpty == true ? result['description'] : null,
        );
        // Note: We would need to add an updateTemplate method to TodoProvider
        // For now, we'll show a message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Template update functionality coming soon!')),
        );
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating template: $e')),
          );
        }
      }
    }
  }

  Future<void> _deleteTemplate(Todo template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Template'),
        content: Text('Delete template "${template.templateName}"?'),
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
        // Note: We would need to add a deleteTemplate method to TodoProvider
        // For now, we'll show a message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Template deletion functionality coming soon!')),
        );
        await _loadTemplates();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting template: $e')),
          );
        }
      }
    }
  }
}
