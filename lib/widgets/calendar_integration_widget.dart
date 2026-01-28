import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';

class CalendarIntegrationWidget extends StatefulWidget {
  const CalendarIntegrationWidget({super.key});

  @override
  State<CalendarIntegrationWidget> createState() => _CalendarIntegrationWidgetState();
}

class _CalendarIntegrationWidgetState extends State<CalendarIntegrationWidget> {
  bool _isLoading = false;
  List<Map<String, dynamic>> _calendarEvents = [];
  List<Map<String, dynamic>> _conflicts = [];
  List<DateTime> _optimalTimes = [];

  @override
  void initState() {
    super.initState();
    _loadCalendarData();
  }

  Future<void> _loadCalendarData() async {
    setState(() => _isLoading = true);

    try {
      final provider = context.read<TodoProvider>();

      // Load calendar events
      final events = await provider.getCalendarEvents(
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 7)),
      );

      // Load conflicts
      final todos = await provider.getTodosWithDueDates();
      final conflicts = await provider.findCalendarConflicts(todos);

      // Load optimal times
      final optimalTimes = await provider.suggestOptimalTimes(
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 1)),
      );

      if (mounted) {
        setState(() {
          _calendarEvents = events;
          _conflicts = conflicts;
          _optimalTimes = optimalTimes;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading calendar data: $e')),
        );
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
                  Icons.calendar_today,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: AppConstants.smallPadding),
                Text(
                  'Calendar Integration',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh calendar data',
                  onPressed: _loadCalendarData,
                ),
              ],
            ),
            const SizedBox(height: AppConstants.defaultPadding),

            if (_isLoading) ...[
              const Center(child: CircularProgressIndicator()),
            ] else ...[
              // Conflicts section
              if (_conflicts.isNotEmpty) ...[
                _buildConflictsSection(),
                const SizedBox(height: AppConstants.defaultPadding),
                const Divider(),
                const SizedBox(height: AppConstants.smallPadding),
              ],

              // Calendar events section
              _buildCalendarEventsSection(),
              const SizedBox(height: AppConstants.defaultPadding),
              const Divider(),
              const SizedBox(height: AppConstants.smallPadding),

              // Optimal times section
              _buildOptimalTimesSection(),
              const SizedBox(height: AppConstants.defaultPadding),
              const Divider(),
              const SizedBox(height: AppConstants.smallPadding),

              // Actions section
              _buildActionsSection(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildConflictsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.warning, color: Colors.orange, size: 20),
            const SizedBox(width: 8),
            Text(
              'Schedule Conflicts (${_conflicts.length})',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.orange,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.smallPadding),

        ..._conflicts.map((conflict) {
          final todo = conflict['todo'];
          final calendarEvent = conflict['calendarEvent'];

          return Card(
            margin: const EdgeInsets.only(bottom: AppConstants.smallPadding),
            color: Colors.orange.withOpacity(0.1),
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.smallPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.schedule, size: 16, color: Colors.orange),
                      const SizedBox(width: 4),
                      const Text(
                        'Time Conflict',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Todo: "${todo.title}"',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    'Conflicts with: "${calendarEvent['title']}"',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    'Time: ${DateFormat('MMM d, yyyy • h:mm a').format(calendarEvent['startTime'] as DateTime)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCalendarEventsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.event, size: 20),
            const SizedBox(width: 8),
            Text(
              'Upcoming Calendar Events (${_calendarEvents.length})',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.smallPadding),

        if (_calendarEvents.isEmpty) ...[
          const Text('No upcoming calendar events'),
        ] else ...[
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _calendarEvents.length,
              itemBuilder: (context, index) {
                final event = _calendarEvents[index];
                return Card(
                  margin: const EdgeInsets.only(right: AppConstants.smallPadding),
                  child: Container(
                    width: 200,
                    padding: const EdgeInsets.all(AppConstants.smallPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event['title'],
                          style: const TextStyle(fontWeight: FontWeight.w500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('MMM d, yyyy').format(event['startTime'] as DateTime),
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '${DateFormat('h:mm a').format(event['startTime'] as DateTime)} - ${DateFormat('h:mm a').format(event['endTime'] as DateTime)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOptimalTimesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.access_time, size: 20),
            const SizedBox(width: 8),
            Text(
              'Suggested Times (${_optimalTimes.length})',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.smallPadding),

        if (_optimalTimes.isEmpty) ...[
          const Text('No optimal time suggestions available'),
        ] else ...[
          Wrap(
            spacing: AppConstants.smallPadding,
            runSpacing: AppConstants.smallPadding,
            children: _optimalTimes.take(4).map((time) {
              return ActionChip(
                avatar: const Icon(Icons.schedule, size: 16),
                label: Text(
                  DateFormat('h:mm a').format(time),
                ),
                onPressed: () => _createTodoAtTime(time),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: AppConstants.smallPadding),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _importCalendarEvents,
                icon: const Icon(Icons.download),
                label: const Text('Import Events'),
              ),
            ),
            const SizedBox(width: AppConstants.smallPadding),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _syncTodosToCalendar,
                icon: const Icon(Icons.sync),
                label: const Text('Sync Todos'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _createTodoAtTime(DateTime time) async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Create Todo at ${DateFormat('h:mm a').format(time)}'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Todo title',
            hintText: 'What do you want to schedule?',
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
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      try {
        await context.read<TodoProvider>().addTodoFromParsedData({
          'title': result,
          'dueDate': time,
          'reminderEnabled': true,
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Todo scheduled for ${DateFormat('h:mm a').format(time)}')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error creating todo: $e')),
          );
        }
      }
    }
  }

  Future<void> _importCalendarEvents() async {
    try {
      final importedTodos = await context.read<TodoProvider>().importCalendarEventsAsTodos(
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 7)),
      );

      for (final todo in importedTodos) {
        await context.read<TodoProvider>().addTodo(todo);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported ${importedTodos.length} calendar events as todos')),
        );
        _loadCalendarData(); // Refresh data
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error importing calendar events: $e')),
        );
      }
    }
  }

  Future<void> _syncTodosToCalendar() async {
    try {
      await context.read<TodoProvider>().syncWithCalendar();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Todos synced to calendar')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error syncing to calendar: $e')),
        );
      }
    }
  }
}
