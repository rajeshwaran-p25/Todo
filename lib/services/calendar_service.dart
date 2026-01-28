import '../models/todo.dart';

class CalendarService {
  static final CalendarService _instance = CalendarService._internal();
  factory CalendarService() => _instance;
  CalendarService._internal();

  // Mock calendar events (in a real implementation, this would connect to system calendar)
  final List<Map<String, dynamic>> _mockCalendarEvents = [
    {
      'id': '1',
      'title': 'Team Meeting',
      'startTime': DateTime(2024, 1, 6, 10, 0),
      'endTime': DateTime(2024, 1, 6, 11, 0),
      'description': 'Weekly team sync',
    },
    {
      'id': '2',
      'title': 'Doctor Appointment',
      'startTime': DateTime(2024, 1, 8, 14, 30),
      'endTime': DateTime(2024, 1, 8, 15, 30),
      'description': 'Annual checkup',
    },
    {
      'id': '3',
      'title': 'Project Deadline',
      'startTime': DateTime(2024, 1, 10, 17, 0),
      'endTime': DateTime(2024, 1, 10, 17, 0),
      'description': 'Submit final report',
    },
  ];

  // Get calendar events for a specific date range
  Future<List<Map<String, dynamic>>> getCalendarEvents({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final start = startDate ?? DateTime.now().subtract(const Duration(days: 1));
    final end = endDate ?? DateTime.now().add(const Duration(days: 30));

    // In a real implementation, this would query the system calendar
    // For now, return mock events within the date range
    return _mockCalendarEvents.where((event) {
      final eventStart = event['startTime'] as DateTime;
      return eventStart.isAfter(start) && eventStart.isBefore(end);
    }).toList();
  }

  // Add todo as calendar event
  Future<bool> addTodoToCalendar(Todo todo) async {
    try {
      if (todo.dueDate == null) return false;

      // In a real implementation, this would add to system calendar
      print('Added todo "${todo.title}" to calendar for ${todo.dueDate}');

      // Mock successful addition
      return true;
    } catch (e) {
      print('Error adding todo to calendar: $e');
      return false;
    }
  }

  // Remove todo from calendar
  Future<bool> removeTodoFromCalendar(String todoId) async {
    try {
      // In a real implementation, this would remove from system calendar
      print('Removed todo $todoId from calendar');
      return true;
    } catch (e) {
      print('Error removing todo from calendar: $e');
      return false;
    }
  }

  // Sync todos with calendar events
  Future<List<Map<String, dynamic>>> findCalendarConflicts(List<Todo> todos) async {
    final conflicts = <Map<String, dynamic>>[];

    try {
      final calendarEvents = await getCalendarEvents(
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 7)),
      );

      for (final todo in todos) {
        if (todo.dueDate == null) continue;

        for (final event in calendarEvents) {
          final eventStart = event['startTime'] as DateTime;
          final eventEnd = event['endTime'] as DateTime;
          final todoTime = todo.dueDate!;

          // Check if todo time conflicts with calendar event
          if (todoTime.isAfter(eventStart.subtract(const Duration(hours: 1))) &&
              todoTime.isBefore(eventEnd.add(const Duration(hours: 1)))) {
            conflicts.add({
              'todo': todo,
              'calendarEvent': event,
              'conflictType': 'time_overlap',
            });
          }
        }
      }
    } catch (e) {
      print('Error finding calendar conflicts: $e');
    }

    return conflicts;
  }

  // Suggest optimal times for todos based on calendar
  Future<List<DateTime>> suggestOptimalTimes({
    required DateTime startDate,
    required DateTime endDate,
    int durationMinutes = 60,
  }) async {
    try {
      final calendarEvents = await getCalendarEvents(
        startDate: startDate,
        endDate: endDate,
      );

      final suggestions = <DateTime>[];
      var currentTime = startDate;

      while (currentTime.isBefore(endDate)) {
        bool isAvailable = true;

        // Check if current time slot conflicts with any calendar events
        for (final event in calendarEvents) {
          final eventStart = event['startTime'] as DateTime;
          final eventEnd = event['endTime'] as DateTime;
          final slotEnd = currentTime.add(Duration(minutes: durationMinutes));

          // Check for overlap
          if ((currentTime.isBefore(eventEnd) && slotEnd.isAfter(eventStart))) {
            isAvailable = false;
            break;
          }
        }

        if (isAvailable) {
          suggestions.add(currentTime);
        }

        // Move to next time slot (1 hour intervals)
        currentTime = currentTime.add(const Duration(hours: 1));
      }

      return suggestions.take(5).toList(); // Return top 5 suggestions
    } catch (e) {
      print('Error suggesting optimal times: $e');
      return [];
    }
  }

  // Get busy/free periods
  Future<List<Map<String, dynamic>>> getAvailability({
    required DateTime date,
    int dayStartHour = 9,
    int dayEndHour = 17,
  }) async {
    try {
      final calendarEvents = await getCalendarEvents(
        startDate: DateTime(date.year, date.month, date.day, dayStartHour),
        endDate: DateTime(date.year, date.month, date.day, dayEndHour),
      );

      final availability = <Map<String, dynamic>>[];
      var currentTime = DateTime(date.year, date.month, date.day, dayStartHour);

      final endOfDay = DateTime(date.year, date.month, date.day, dayEndHour);

      while (currentTime.isBefore(endOfDay)) {
        final slotEnd = currentTime.add(const Duration(hours: 1));
        bool isBusy = false;

        for (final event in calendarEvents) {
          final eventStart = event['startTime'] as DateTime;
          final eventEnd = event['endTime'] as DateTime;

          if ((currentTime.isBefore(eventEnd) && slotEnd.isAfter(eventStart))) {
            isBusy = true;
            availability.add({
              'startTime': currentTime,
              'endTime': slotEnd,
              'status': 'busy',
              'event': event,
            });
            break;
          }
        }

        if (!isBusy) {
          availability.add({
            'startTime': currentTime,
            'endTime': slotEnd,
            'status': 'free',
          });
        }

        currentTime = slotEnd;
      }

      return availability;
    } catch (e) {
      print('Error getting availability: $e');
      return [];
    }
  }

  // Import calendar events as todos
  Future<List<Todo>> importCalendarEventsAsTodos({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final calendarEvents = await getCalendarEvents(
        startDate: startDate,
        endDate: endDate,
      );

      final todos = <Todo>[];

      for (final event in calendarEvents) {
        final todo = Todo(
          title: '📅 ${event['title']}',
          description: event['description'],
          dueDate: event['startTime'],
          categories: ['Calendar'],
          reminderEnabled: true,
          reminderIntervalMinutes: 15, // 15 minutes before
        );
        todos.add(todo);
      }

      return todos;
    } catch (e) {
      print('Error importing calendar events: $e');
      return [];
    }
  }
}
