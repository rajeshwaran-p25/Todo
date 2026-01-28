import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/calendar_event.dart';
import '../services/calendar_sync_service.dart';
import '../utils/constants.dart';

class EnhancedCalendarView extends StatefulWidget {
  const EnhancedCalendarView({super.key});

  @override
  State<EnhancedCalendarView> createState() => _EnhancedCalendarViewState();
}

class _EnhancedCalendarViewState extends State<EnhancedCalendarView> {
  final CalendarSyncService _syncService = CalendarSyncService();
  DateTime _selectedDate = DateTime.now();
  List<CalendarEvent> _eventsForSelectedDate = [];
  List<CalendarEvent> _eventsForRange = [];
  bool _isLoading = false;
  _CalendarViewMode _viewMode = _CalendarViewMode.week;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Widget _buildMonthView() {
    final firstOfMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
    final daysInMonth = DateTime(_selectedDate.year, _selectedDate.month + 1, 0).day;
    final leadingEmptyDays = firstOfMonth.weekday - 1;
    final totalCells = leadingEmptyDays + daysInMonth;
    final rows = (totalCells / 7).ceil();
    final cellCount = rows * 7;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.defaultPadding),
      child: Column(
        children: [
          Row(
            children: List.generate(7, (i) {
              final day = DateTime(2020, 1, i + 6);
              return Expanded(
                child: Center(
                  child: Text(
                    DateFormat('EEE').format(day),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.1,
              ),
              itemCount: cellCount,
              itemBuilder: (context, index) {
                final dayNumber = index - leadingEmptyDays + 1;
                if (dayNumber < 1 || dayNumber > daysInMonth) {
                  return const SizedBox.shrink();
                }

                final day = DateTime(_selectedDate.year, _selectedDate.month, dayNumber);
                final isSelected = _isSameDay(day, _selectedDate);
                final isToday = _isSameDay(day, DateTime.now());
                final hasEvents = _eventsForRange.any((e) => _isSameDay(e.startTime, day));

                return InkWell(
                  onTap: () {
                    setState(() => _selectedDate = day);
                    _loadEvents();
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: isToday && !isSelected
                          ? Border.all(
                              color: Theme.of(context).colorScheme.primary,
                              width: 2,
                            )
                          : null,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(
                          '$dayNumber',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        if (hasEvents)
                          Positioned(
                            bottom: 6,
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white
                                    : Theme.of(context).colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_viewMode == _CalendarViewMode.week) {
      return _buildWeekEventsList();
    }
    return _buildEventsList();
  }

  Widget _buildWeekEventsList() {
    final start = _startOfWeek(_selectedDate);
    final days = List.generate(7, (i) => start.add(Duration(days: i)));
    final grouped = <DateTime, List<CalendarEvent>>{};
    for (final day in days) {
      grouped[DateTime(day.year, day.month, day.day)] = [];
    }
    for (final event in _eventsForRange) {
      final key = DateTime(event.startTime.year, event.startTime.month, event.startTime.day);
      if (grouped.containsKey(key)) {
        grouped[key]!.add(event);
      }
    }
    for (final entry in grouped.entries) {
      entry.value.sort((a, b) => a.startTime.compareTo(b.startTime));
    }

    return ListView(
      padding: const EdgeInsets.all(AppConstants.defaultPadding),
      children: [
        for (final day in days) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 8),
            child: Text(
              DateFormat('EEE, MMM d').format(day),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if ((grouped[DateTime(day.year, day.month, day.day)] ?? []).isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'No events',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            ...grouped[DateTime(day.year, day.month, day.day)]!.map(_buildEventCard),
        ],
      ],
    );
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    try {
      await _syncService.initialize();

      if (_viewMode == _CalendarViewMode.day) {
        _eventsForSelectedDate = await _syncService.getEventsForDate(_selectedDate);
        _eventsForRange = [];
      } else if (_viewMode == _CalendarViewMode.week) {
        final start = _startOfWeek(_selectedDate);
        final end = start.add(const Duration(days: 7));
        _eventsForRange = _getEventsForRange(start, end);
        _eventsForSelectedDate = await _syncService.getEventsForDate(_selectedDate);
      } else {
        final start = DateTime(_selectedDate.year, _selectedDate.month, 1);
        final end = DateTime(_selectedDate.year, _selectedDate.month + 1, 1);
        _eventsForRange = _getEventsForRange(start, end);
        _eventsForSelectedDate = await _syncService.getEventsForDate(_selectedDate);
      }
    } catch (e) {
      _eventsForSelectedDate = [];
      _eventsForRange = [];
      print('EnhancedCalendarView: Error loading events: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final calendarHeight = _viewMode == _CalendarViewMode.month
            ? math.min(380.0, constraints.maxHeight * 0.55)
            : 80.0;

        return Column(
          children: [
            _buildCalendarHeader(),
            const Divider(),
            SizedBox(
              height: calendarHeight,
              child: _viewMode == _CalendarViewMode.month
                  ? _buildMonthView()
                  : _buildWeekView(),
            ),
            const Divider(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildBody(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCalendarHeader() {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.defaultPadding),
      child: Row(
        children: [
          _buildViewModeSwitcher(),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () {
              setState(() {
                if (_viewMode == _CalendarViewMode.day) {
                  _selectedDate = _selectedDate.subtract(const Duration(days: 1));
                } else {
                  _selectedDate = DateTime(
                    _selectedDate.year,
                    _selectedDate.month - 1,
                    _selectedDate.day,
                  );
                }
              });
              _loadEvents();
            },
          ),
          Expanded(
            child: Center(
              child: Text(
                _viewMode == _CalendarViewMode.day
                    ? DateFormat('MMM d, yyyy').format(_selectedDate)
                    : DateFormat('MMMM yyyy').format(_selectedDate),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () {
              setState(() {
                if (_viewMode == _CalendarViewMode.day) {
                  _selectedDate = _selectedDate.add(const Duration(days: 1));
                } else {
                  _selectedDate = DateTime(
                    _selectedDate.year,
                    _selectedDate.month + 1,
                    _selectedDate.day,
                  );
                }
              });
              _loadEvents();
            },
          ),
          IconButton(
            icon: const Icon(Icons.today),
            onPressed: () {
              setState(() {
                _selectedDate = DateTime.now();
              });
              _loadEvents();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildViewModeSwitcher() {
    return ToggleButtons(
      isSelected: [
        _viewMode == _CalendarViewMode.day,
        _viewMode == _CalendarViewMode.week,
        _viewMode == _CalendarViewMode.month,
      ],
      onPressed: (index) {
        setState(() {
          if (index == 0) {
            _viewMode = _CalendarViewMode.day;
          } else if (index == 1) {
            _viewMode = _CalendarViewMode.week;
          } else {
            _viewMode = _CalendarViewMode.month;
          }
        });
        _loadEvents();
      },
      borderRadius: BorderRadius.circular(12),
      children: const [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text('Day'),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text('Week'),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text('Month'),
        ),
      ],
    );
  }

  Widget _buildWeekView() {
    final startOfWeek = _startOfWeek(_selectedDate);
    final days = List.generate(7, (index) => startOfWeek.add(Duration(days: index)));

    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppConstants.defaultPadding),
        itemCount: days.length,
        itemBuilder: (context, index) {
          final day = days[index];
          final isSelected = day.day == _selectedDate.day &&
              day.month == _selectedDate.month &&
              day.year == _selectedDate.year;
          final isToday = day.day == DateTime.now().day &&
              day.month == DateTime.now().month &&
              day.year == DateTime.now().year;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedDate = day;
              });
              _loadEvents();
            },
            child: Container(
              width: 60,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: isToday && !isSelected
                    ? Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2,
                      )
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('EEE').format(day),
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    day.day.toString(),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEventsList() {
    if (_eventsForSelectedDate.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.event_available,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No events for this day',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppConstants.defaultPadding),
      itemCount: _eventsForSelectedDate.length,
      itemBuilder: (context, index) {
        final event = _eventsForSelectedDate[index];
        return _buildEventCard(event);
      },
    );
  }

  Widget _buildEventCard(CalendarEvent event) {
    final providerColor = _getProviderColor(event.provider);
    final startTime = DateFormat('h:mm a').format(event.startTime);
    final endTime = DateFormat('h:mm a').format(event.endTime);

    return Card(
      margin: const EdgeInsets.only(bottom: AppConstants.defaultPadding),
      child: InkWell(
        onTap: () => _showEventDetails(event),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.defaultPadding),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 60,
                decoration: BoxDecoration(
                  color: providerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: AppConstants.defaultPadding),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            event.title,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: providerColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _getProviderName(event.provider),
                            style: TextStyle(
                              color: providerColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$startTime - $endTime',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (event.location != null) ...[
                          const SizedBox(width: 12),
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              event.location!,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (event.description != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        event.description!,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.smallPadding),
              Icon(
                Icons.notifications_active,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEventDetails(CalendarEvent event) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.defaultPadding * 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event.title,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.defaultPadding),
                _buildDetailRow(
                  Icons.access_time,
                  'Time',
                  '${DateFormat('MMM dd, yyyy • h:mm a').format(event.startTime)} - ${DateFormat('h:mm a').format(event.endTime)}',
                ),
                if (event.location != null)
                  _buildDetailRow(Icons.location_on, 'Location', event.location!),
                _buildDetailRow(
                  Icons.calendar_today,
                  'Calendar',
                  _getProviderName(event.provider),
                ),
                if (event.description != null) ...[
                  const SizedBox(height: AppConstants.defaultPadding),
                  const Divider(),
                  const SizedBox(height: AppConstants.defaultPadding),
                  Text(
                    'Description',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.description!,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
                if (event.attendees.isNotEmpty) ...[
                  const SizedBox(height: AppConstants.defaultPadding),
                  const Divider(),
                  const SizedBox(height: AppConstants.defaultPadding),
                  Text(
                    'Attendees (${event.attendees.length})',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...event.attendees.map((attendee) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.person, size: 16),
                        const SizedBox(width: 8),
                        Text(attendee),
                      ],
                    ),
                  )),
                ],
                const SizedBox(height: AppConstants.defaultPadding),
                const Divider(),
                const SizedBox(height: AppConstants.defaultPadding),
                Row(
                  children: [
                    const Icon(Icons.notifications_active, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'Reminders: 15 min & 5 min before',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.smallPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getProviderColor(CalendarProvider provider) {
    switch (provider) {
      case CalendarProvider.google:
        return Colors.blue;
      case CalendarProvider.outlook:
        return Colors.orange;
      case CalendarProvider.local:
        return Colors.grey;
    }
  }

  String _getProviderName(CalendarProvider provider) {
    switch (provider) {
      case CalendarProvider.google:
        return 'Google';
      case CalendarProvider.outlook:
        return 'Outlook';
      case CalendarProvider.local:
        return 'Local';
    }
  }

  DateTime _startOfWeek(DateTime date) {
    return date.subtract(Duration(days: date.weekday - 1));
  }

  List<CalendarEvent> _getEventsForRange(DateTime start, DateTime end) {
    final events = _syncService.cachedEvents.where((event) {
      return event.startTime.isAfter(start.subtract(const Duration(seconds: 1))) &&
          event.startTime.isBefore(end);
    }).toList();
    events.sort((a, b) => a.startTime.compareTo(b.startTime));
    return events;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

enum _CalendarViewMode {
  day,
  week,
  month,
}
