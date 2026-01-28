import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';
import 'calendar_integration_widget.dart';

class HomeCalendarWidget extends StatefulWidget {
  const HomeCalendarWidget({super.key});

  @override
  State<HomeCalendarWidget> createState() => _HomeCalendarWidgetState();
}

class _HomeCalendarWidgetState extends State<HomeCalendarWidget> {
  List<Map<String, dynamic>> _calendarEvents = [];
  List<Map<String, dynamic>> _conflicts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCalendarData();
  }

  Future<void> _loadCalendarData() async {
    try {
      final provider = context.read<TodoProvider>();

      // Load calendar events for next 3 days
      final events = await provider.getCalendarEvents(
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 3)),
      );

      // Load conflicts
      final todos = await provider.getTodosWithDueDates();
      final conflicts = await provider.findCalendarConflicts(todos);

      if (mounted) {
        setState(() {
          _calendarEvents = events.take(3).toList(); // Show only next 3 events
          _conflicts = conflicts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      debugPrint('Error loading calendar data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: AppConstants.defaultPadding),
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
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Calendar',
                  style: TextStyle(fontWeight: FontWeight.w500, fontSize: 16),
                ),
                const Spacer(),
                if (_conflicts.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_conflicts.length} conflict${_conflicts.length > 1 ? 's' : ''}',
                      style: const TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                IconButton(
                  icon: const Icon(Icons.more_horiz, size: 20),
                  onPressed: () => _openFullCalendar(context),
                  tooltip: 'Open full calendar',
                ),
              ],
            ),
            const SizedBox(height: AppConstants.defaultPadding),

            if (_isLoading) ...[
              const SizedBox(
                height: 60,
                child: Center(child: CircularProgressIndicator()),
              ),
            ] else if (_calendarEvents.isEmpty && _conflicts.isEmpty) ...[
              const SizedBox(
                height: 60,
                child: Center(
                  child: Text(
                    'No upcoming events',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
            ] else ...[
              // Show conflicts first if any
              if (_conflicts.isNotEmpty) ...[
                ..._conflicts.take(2).map((conflict) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning, color: Colors.orange, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Conflict: ${(conflict['todo'] as dynamic).title}',
                          style: const TextStyle(fontSize: 12),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                )),
              ],

              // Show upcoming events
              if (_calendarEvents.isNotEmpty) ...[
                ..._calendarEvents.map((event) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event['title'] as String,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              _formatEventTime(event),
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
              ],

              // Show "View More" if there are more events
              if (_calendarEvents.length >= 3 || _conflicts.length > 2) ...[
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () => _openFullCalendar(context),
                    child: const Text('View Full Calendar'),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  String _formatEventTime(Map<String, dynamic> event) {
    final startTime = event['startTime'] as DateTime;
    final endTime = event['endTime'] as DateTime;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDate = DateTime(startTime.year, startTime.month, startTime.day);

    String dateStr;
    if (eventDate == today) {
      dateStr = 'Today';
    } else if (eventDate == today.add(const Duration(days: 1))) {
      dateStr = 'Tomorrow';
    } else {
      dateStr = '${startTime.month}/${startTime.day}';
    }

    final timeStr = '${DateFormat('h:mm a').format(startTime)} - ${DateFormat('h:mm a').format(endTime)}';

    return '$dateStr $timeStr';
  }

  void _openFullCalendar(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        minChildSize: 0.6,
        maxChildSize: 0.95,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: CalendarIntegrationWidget(),
        ),
      ),
    );
  }
}
