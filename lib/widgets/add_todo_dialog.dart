import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/todo.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import 'recurring_settings_dialog.dart';

class AddTodoDialog extends StatefulWidget {
  final Todo? todo;

  const AddTodoDialog({super.key, this.todo});

  @override
  State<AddTodoDialog> createState() => _AddTodoDialogState();
}

class _AddTodoDialogState extends State<AddTodoDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();

  bool _reminderEnabled = false;
  int _reminderIntervalMinutes = AppConstants.defaultReminderInterval;
  DateTime? _dueDate;
  TodoPriority _priority = TodoPriority.medium;
  final List<String> _categories = [];
  final List<String> _tags = [];
  RecurrenceType _recurrenceType = RecurrenceType.none;
  int _recurrenceInterval = 1;
  DateTime? _recurrenceEndDate;
  List<WeekDay>? _recurrenceWeekDays;
  int? _recurrenceDayOfMonth;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.todo != null) {
      _titleController.text = widget.todo!.title;
      _descriptionController.text = widget.todo!.description ?? '';
      _reminderEnabled = widget.todo!.reminderEnabled;
      _reminderIntervalMinutes = widget.todo!.reminderIntervalMinutes;
      _dueDate = widget.todo!.dueDate;
      _priority = widget.todo!.priority;
      _categories.addAll(widget.todo!.categories);
      _tags.addAll(widget.todo!.tags);
      _recurrenceType = widget.todo!.recurrenceType;
      _recurrenceInterval = widget.todo!.recurrenceInterval;
      _recurrenceEndDate = widget.todo!.recurrenceEndDate;
      _recurrenceWeekDays = widget.todo!.recurrenceWeekDays;
      _recurrenceDayOfMonth = widget.todo!.recurrenceDayOfMonth;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.todo != null;

    return AlertDialog(
      title: Text(isEditing ? AppStrings.editTodo : AppStrings.addTodo),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title field
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title *',
                  hintText: 'Enter todo title...',
                  border: OutlineInputBorder(),
                ),
                validator: ValidationHelpers.validateTodoTitle,
                autofocus: true,
              ),

              const SizedBox(height: AppConstants.defaultPadding),

              // Description field
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Enter description (optional)...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),

              const SizedBox(height: AppConstants.defaultPadding),

              // Due date picker
              _buildDueDatePicker(),

              const SizedBox(height: AppConstants.defaultPadding),

              // Priority selection
              _buildPrioritySelector(),

              const SizedBox(height: AppConstants.defaultPadding),

              // Category and tag selection
              _buildCategoryAndTagSelector(),

              const SizedBox(height: AppConstants.defaultPadding),

              // Recurring settings
              _buildRecurringSettings(),

              const SizedBox(height: AppConstants.defaultPadding),

              // Reminder settings
              _buildReminderSettings(),

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: AppConstants.defaultPadding),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _isLoading ? null : _saveTodo,
          child: Text(isEditing ? AppStrings.save : AppStrings.addTodo),
        ),
      ],
    );
  }

  Widget _buildDueDatePicker() {
    return InkWell(
      onTap: _selectDueDate,
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Due Date',
          border: OutlineInputBorder(),
          suffixIcon: Icon(Icons.calendar_today),
        ),
        child: Text(
          _dueDate != null
              ? DateTimeHelpers.formatDate(_dueDate!)
              : 'No due date',
          style: TextStyle(
            color: _dueDate != null
                ? Theme.of(context).colorScheme.onSurface
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildPrioritySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Priority', style: TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: AppConstants.smallPadding),
        Row(
          children: TodoPriority.values.map((priority) {
            return Expanded(
              child: RadioListTile<TodoPriority>(
                title: Text(_getPriorityDisplayName(priority)),
                value: priority,
                groupValue: _priority,
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _priority = value);
                  }
                },
                contentPadding: EdgeInsets.zero,
                dense: true,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCategoryAndTagSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Categories
        const Text('Categories', style: TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: AppConstants.smallPadding),
        Wrap(
          spacing: AppConstants.smallPadding,
          runSpacing: AppConstants.smallPadding,
          children: [
            ..._categories.map((category) => Chip(
              label: Text(category),
              onDeleted: () => setState(() => _categories.remove(category)),
              deleteIcon: const Icon(Icons.close, size: 16),
            )),
            ActionChip(
              label: const Text('+ Add Category'),
              onPressed: _addCategory,
              avatar: const Icon(Icons.add, size: 16),
            ),
          ],
        ),

        const SizedBox(height: AppConstants.defaultPadding),

        // Tags
        const Text('Tags', style: TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: AppConstants.smallPadding),
        Wrap(
          spacing: AppConstants.smallPadding,
          runSpacing: AppConstants.smallPadding,
          children: [
            ..._tags.map((tag) => Chip(
              label: Text(tag),
              onDeleted: () => setState(() => _tags.remove(tag)),
              deleteIcon: const Icon(Icons.close, size: 16),
            )),
            ActionChip(
              label: const Text('+ Add Tag'),
              onPressed: _addTag,
              avatar: const Icon(Icons.add, size: 16),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecurringSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Recurring', style: TextStyle(fontWeight: FontWeight.w500)),
            TextButton.icon(
              onPressed: _openRecurringSettings,
              icon: const Icon(Icons.settings),
              label: const Text('Configure'),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.smallPadding),
        Container(
          padding: const EdgeInsets.all(AppConstants.smallPadding),
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.outline),
            borderRadius: BorderRadius.circular(AppConstants.smallBorderRadius),
          ),
          child: Row(
            children: [
              Icon(
                _recurrenceType == RecurrenceType.none ? Icons.repeat : Icons.repeat_one,
                size: 20,
                color: _recurrenceType == RecurrenceType.none
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: AppConstants.smallPadding),
              Expanded(
                child: Text(
                  _getRecurrenceDescription(),
                  style: TextStyle(
                    color: _recurrenceType == RecurrenceType.none
                        ? Theme.of(context).colorScheme.onSurfaceVariant
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getRecurrenceDescription() {
    if (_recurrenceType == RecurrenceType.none) {
      return 'No recurrence';
    }

    final interval = _recurrenceInterval;
    switch (_recurrenceType) {
      case RecurrenceType.daily:
        return interval == 1 ? 'Daily' : 'Every $interval days';
      case RecurrenceType.weekly:
        if (_recurrenceWeekDays != null && _recurrenceWeekDays!.isNotEmpty) {
          final days = _recurrenceWeekDays!.map((d) => _getDayAbbrev(d)).join(', ');
          return 'Weekly on $days';
        }
        return interval == 1 ? 'Weekly' : 'Every $interval weeks';
      case RecurrenceType.monthly:
        if (_recurrenceDayOfMonth != null) {
          return 'Monthly on day $_recurrenceDayOfMonth';
        }
        return interval == 1 ? 'Monthly' : 'Every $interval months';
      default:
        return 'No recurrence';
    }
  }

  String _getDayAbbrev(WeekDay day) {
    const abbrevs = {
      WeekDay.monday: 'Mon',
      WeekDay.tuesday: 'Tue',
      WeekDay.wednesday: 'Wed',
      WeekDay.thursday: 'Thu',
      WeekDay.friday: 'Fri',
      WeekDay.saturday: 'Sat',
      WeekDay.sunday: 'Sun',
    };
    return abbrevs[day] ?? '';
  }

  Future<void> _openRecurringSettings() async {
    await showDialog(
      context: context,
      builder: (context) => RecurringSettingsDialog(
        initialRecurrenceType: _recurrenceType,
        initialInterval: _recurrenceInterval,
        initialEndDate: _recurrenceEndDate,
        initialWeekDays: _recurrenceWeekDays,
        initialDayOfMonth: _recurrenceDayOfMonth,
        onSave: (type, interval, endDate, weekDays, dayOfMonth) {
          setState(() {
            _recurrenceType = type;
            _recurrenceInterval = interval;
            _recurrenceEndDate = endDate;
            _recurrenceWeekDays = weekDays;
            _recurrenceDayOfMonth = dayOfMonth;
          });
        },
      ),
    );
  }

  Widget _buildReminderSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Reminder toggle
        SwitchListTile(
          title: const Text(AppStrings.reminderEnabled),
          value: _reminderEnabled,
          onChanged: (value) => setState(() => _reminderEnabled = value),
          contentPadding: EdgeInsets.zero,
        ),

        // Reminder interval selector
        if (_reminderEnabled) ...[
          const SizedBox(height: AppConstants.smallPadding),
          DropdownButtonFormField<int>(
            value: _reminderIntervalMinutes,
            decoration: const InputDecoration(
              labelText: 'Reminder Interval',
              border: OutlineInputBorder(),
            ),
            items: AppConstants.reminderIntervals.map((interval) {
              return DropdownMenuItem<int>(
                value: interval,
                child: Text(StringHelpers.formatReminderInterval(interval)),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _reminderIntervalMinutes = value);
              }
            },
          ),
        ],
      ],
    );
  }

  Future<void> _selectDueDate() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 2)), // 2 years ahead
    );

    if (pickedDate != null) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_dueDate ?? now),
      );

      if (pickedTime != null) {
        setState(() {
          _dueDate = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  String _getPriorityDisplayName(TodoPriority priority) {
    switch (priority) {
      case TodoPriority.low:
        return 'Low';
      case TodoPriority.medium:
        return 'Medium';
      case TodoPriority.high:
        return 'High';
    }
  }

  Future<void> _addCategory() async {
    final category = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Category'),
        content: TextField(
          controller: _categoryController,
          decoration: const InputDecoration(
            labelText: 'Category name',
            hintText: 'e.g., Work, Personal, Shopping',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final category = _categoryController.text.trim();
              if (category.isNotEmpty) {
                Navigator.of(context).pop(category);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (category != null && category.isNotEmpty && !_categories.contains(category)) {
      setState(() => _categories.add(category));
    }
    _categoryController.clear();
  }

  Future<void> _addTag() async {
    final tag = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Tag'),
        content: TextField(
          controller: _categoryController,
          decoration: const InputDecoration(
            labelText: 'Tag name',
            hintText: 'e.g., urgent, meeting, project',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final tag = _categoryController.text.trim();
              if (tag.isNotEmpty) {
                Navigator.of(context).pop(tag);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (tag != null && tag.isNotEmpty && !_tags.contains(tag)) {
      setState(() => _tags.add(tag));
    }
    _categoryController.clear();
  }

  Future<void> _saveTodo() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final todo = Todo(
        id: widget.todo?.id,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        isCompleted: widget.todo?.isCompleted ?? false,
        createdAt: widget.todo?.createdAt,
        dueDate: _dueDate,
        reminderEnabled: _reminderEnabled,
        reminderIntervalMinutes: _reminderIntervalMinutes,
        lastReminderAt: widget.todo?.lastReminderAt,
        recurrenceType: _recurrenceType,
        recurrenceInterval: _recurrenceInterval,
        recurrenceEndDate: _recurrenceEndDate,
        recurrenceWeekDays: _recurrenceWeekDays,
        recurrenceDayOfMonth: _recurrenceDayOfMonth,
        priority: _priority,
        categories: _categories,
        tags: _tags,
      );

      final success = widget.todo != null
          ? await context.read<TodoProvider>().updateTodo(todo)
          : await context.read<TodoProvider>().addTodo(todo);

      if (success && mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving todo: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
