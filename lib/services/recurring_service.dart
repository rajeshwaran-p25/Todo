import '../models/todo.dart';
import '../database/database_helper.dart';

class RecurringService {
  static final RecurringService _instance = RecurringService._internal();
  factory RecurringService() => _instance;
  RecurringService._internal();

  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Process all recurring todos and create new instances if needed
  Future<int> processRecurringTodos() async {
    try {
      final recurringTodos = await _databaseHelper.getRecurringTodosNeedingInstances();
      int instancesCreated = 0;

      for (final todo in recurringTodos) {
        if (todo.shouldContinueRecurrence()) {
          final nextDueDate = todo.getNextOccurrence();

          if (nextDueDate != null) {
            // Check if instance already exists for this date
            final existingInstances = await _databaseHelper.getRecurringInstances(todo.id);
            final instanceExists = existingInstances.any((instance) {
              return instance.dueDate != null &&
                     instance.dueDate!.year == nextDueDate.year &&
                     instance.dueDate!.month == nextDueDate.month &&
                     instance.dueDate!.day == nextDueDate.day;
            });

            if (!instanceExists) {
              final newInstance = todo.createRecurringInstance(nextDueDate);
              await _databaseHelper.insertTodo(newInstance);
              instancesCreated++;

              print('Created recurring instance for: ${todo.title} - Due: $nextDueDate');
            }
          }
        }
      }

      return instancesCreated;
    } catch (e) {
      print('Error processing recurring todos: $e');
      return 0;
    }
  }

  // Create a recurring todo
  Future<String?> createRecurringTodo({
    required String title,
    String? description,
    required DateTime startDate,
    required RecurrenceType recurrenceType,
    int recurrenceInterval = 1,
    DateTime? recurrenceEndDate,
    List<WeekDay>? recurrenceWeekDays,
    int? recurrenceDayOfMonth,
    TodoPriority priority = TodoPriority.medium,
    List<String> categories = const [],
    List<String> tags = const [],
    bool reminderEnabled = false,
    int reminderIntervalMinutes = 30,
  }) async {
    try {
      final todo = Todo(
        title: title,
        description: description,
        dueDate: startDate,
        recurrenceType: recurrenceType,
        recurrenceInterval: recurrenceInterval,
        recurrenceEndDate: recurrenceEndDate,
        recurrenceWeekDays: recurrenceWeekDays,
        recurrenceDayOfMonth: recurrenceDayOfMonth,
        priority: priority,
        categories: categories,
        tags: tags,
        reminderEnabled: reminderEnabled,
        reminderIntervalMinutes: reminderIntervalMinutes,
      );

      final id = await _databaseHelper.insertTodo(todo);
      return id > 0 ? todo.id : null;
    } catch (e) {
      print('Error creating recurring todo: $e');
      return null;
    }
  }

  // Update recurring todo settings
  Future<bool> updateRecurringSettings(
    String todoId, {
    RecurrenceType? recurrenceType,
    int? recurrenceInterval,
    DateTime? recurrenceEndDate,
    List<WeekDay>? recurrenceWeekDays,
    int? recurrenceDayOfMonth,
  }) async {
    try {
      final todo = await _databaseHelper.getTodo(todoId);
      if (todo == null) return false;

      final updatedTodo = todo.copyWith(
        recurrenceType: recurrenceType ?? todo.recurrenceType,
        recurrenceInterval: recurrenceInterval ?? todo.recurrenceInterval,
        recurrenceEndDate: recurrenceEndDate ?? todo.recurrenceEndDate,
        recurrenceWeekDays: recurrenceWeekDays ?? todo.recurrenceWeekDays,
        recurrenceDayOfMonth: recurrenceDayOfMonth ?? todo.recurrenceDayOfMonth,
      );

      await _databaseHelper.updateTodo(updatedTodo);
      return true;
    } catch (e) {
      print('Error updating recurring settings: $e');
      return false;
    }
  }

  // Stop recurring for a todo
  Future<bool> stopRecurring(String todoId) async {
    try {
      final todo = await _databaseHelper.getTodo(todoId);
      if (todo == null) return false;

      final updatedTodo = todo.copyWith(
        recurrenceType: RecurrenceType.none,
        recurrenceEndDate: null,
        recurrenceWeekDays: null,
        recurrenceDayOfMonth: null,
      );

      await _databaseHelper.updateTodo(updatedTodo);
      return true;
    } catch (e) {
      print('Error stopping recurring: $e');
      return false;
    }
  }

  // Get upcoming instances for a recurring todo
  Future<List<DateTime>> getUpcomingInstances(String todoId, {int count = 5}) async {
    try {
      final todo = await _databaseHelper.getTodo(todoId);
      if (todo == null || !todo.isRecurring) return [];

      final instances = <DateTime>[];
      DateTime? nextDate = todo.dueDate;

      for (int i = 0; i < count && nextDate != null; i++) {
        nextDate = todo.getNextOccurrence(fromDate: nextDate);
        if (nextDate != null) {
          instances.add(nextDate);
        }
      }

      return instances;
    } catch (e) {
      print('Error getting upcoming instances: $e');
      return [];
    }
  }

  // Clean up old completed recurring instances (older than 30 days)
  Future<int> cleanupOldInstances() async {
    try {
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      // Get all completed todos that are instances (have parentId)
      final maps = await _databaseHelper.database.then((db) => db.query(
        'todos',
        where: 'isCompleted = 1 AND parentId IS NOT NULL AND createdAt < ?',
        whereArgs: [thirtyDaysAgo.toIso8601String()],
      ));

      int deletedCount = 0;
      for (final map in maps) {
        await _databaseHelper.deleteTodo(map['id'] as String);
        deletedCount++;
      }

      return deletedCount;
    } catch (e) {
      print('Error cleaning up old instances: $e');
      return 0;
    }
  }

  // Get recurrence pattern description
  String getRecurrenceDescription(Todo todo) {
    if (!todo.isRecurring) return 'No recurrence';

    final interval = todo.recurrenceInterval;
    switch (todo.recurrenceType) {
      case RecurrenceType.daily:
        return interval == 1 ? 'Daily' : 'Every $interval days';

      case RecurrenceType.weekly:
        if (todo.recurrenceWeekDays != null && todo.recurrenceWeekDays!.isNotEmpty) {
          final days = todo.recurrenceWeekDays!.map((d) => _getDayAbbrev(d)).join(', ');
          return 'Weekly on $days';
        }
        return interval == 1 ? 'Weekly' : 'Every $interval weeks';

      case RecurrenceType.monthly:
        if (todo.recurrenceDayOfMonth != null) {
          return 'Monthly on day ${todo.recurrenceDayOfMonth}';
        }
        return interval == 1 ? 'Monthly' : 'Every $interval months';

      default:
        return 'No recurrence';
    }
  }

  String _getDayAbbrev(WeekDay day) {
    switch (day) {
      case WeekDay.monday: return 'Mon';
      case WeekDay.tuesday: return 'Tue';
      case WeekDay.wednesday: return 'Wed';
      case WeekDay.thursday: return 'Thu';
      case WeekDay.friday: return 'Fri';
      case WeekDay.saturday: return 'Sat';
      case WeekDay.sunday: return 'Sun';
    }
  }
}
