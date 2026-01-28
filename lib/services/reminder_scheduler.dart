import 'dart:async';
import '../models/todo.dart';
import '../database/database_helper.dart';
import 'notification_service.dart';
import 'recurring_service.dart';

class ReminderScheduler {
  static final ReminderScheduler _instance = ReminderScheduler._internal();
  factory ReminderScheduler() => _instance;
  ReminderScheduler._internal();

  Timer? _checkTimer;
  bool _isRunning = false;
  final Duration _checkInterval = const Duration(minutes: 1); // Check every minute

  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final NotificationService _notificationService = NotificationService();
  final RecurringService _recurringService = RecurringService();

  void startScheduler() {
    if (_isRunning) return;

    _isRunning = true;
    _checkTimer = Timer.periodic(_checkInterval, (_) => _checkAndShowReminders());
    print('Reminder scheduler started');
  }

  void stopScheduler() {
    _checkTimer?.cancel();
    _checkTimer = null;
    _isRunning = false;
    print('Reminder scheduler stopped');
  }

  Future<void> _checkAndShowReminders() async {
    try {
      // Get all todos that need reminders
      final todosNeedingReminders = await _databaseHelper.getTodosNeedingReminders();

      for (final todo in todosNeedingReminders) {
        if (todo.shouldShowReminder()) {
          // Show notification
          await _notificationService.showTodoReminder(todo);

          // Update last reminder time
          await _databaseHelper.updateLastReminderTime(todo.id, DateTime.now());

          print('Reminder shown for todo: ${todo.title}');
        }
      }

      // Check for due date notifications (1 hour before due date)
      await _checkDueDateNotifications();

      // Process recurring todos (create new instances)
      await _recurringService.processRecurringTodos();

    } catch (e, st) {
      print('Error checking reminders: $e');
      print(st);
    }
  }

  Future<void> _checkDueDateNotifications() async {
    try {
      final now = DateTime.now();
      final oneHourFromNow = now.add(const Duration(hours: 1));

      // Get all incomplete todos with due dates
      final todosWithDueDates = await _databaseHelper.getFilteredTodos(
        isCompleted: false,
        hasDueDate: true,
      );

      for (final todo in todosWithDueDates) {
        if (todo.dueDate != null) {
          final timeUntilDue = todo.dueDate!.difference(now);

          // Show notification 1 hour before due date
          if (timeUntilDue.inHours == 1 && timeUntilDue.inMinutes.remainder(60) < _checkInterval.inMinutes) {
            await _notificationService.showTodoReminder(todo.copyWith(
              title: 'Due Soon: ${todo.title}',
              description: 'This task is due in 1 hour',
            ));
            print('Due date notification shown for todo: ${todo.title}');
          }

          // Show notification when due
          if (timeUntilDue.isNegative && timeUntilDue.abs().inMinutes < _checkInterval.inMinutes) {
            await _notificationService.showTodoReminder(todo.copyWith(
              title: 'Overdue: ${todo.title}',
              description: 'This task is now overdue',
            ));
            print('Overdue notification shown for todo: ${todo.title}');
          }
        }
      }
    } catch (e) {
      print('Error checking due date notifications: $e');
    }
  }

  // Manual trigger for testing or immediate reminders
  Future<void> triggerReminderCheck() async {
    await _checkAndShowReminders();
  }

  // Get todos that will have reminders soon (within next hour)
  Future<List<Todo>> getUpcomingReminders() async {
    final todosNeedingReminders = await _databaseHelper.getTodosNeedingReminders();
    final now = DateTime.now();
    final oneHourFromNow = now.add(const Duration(hours: 1));

    return todosNeedingReminders.where((todo) {
      if (todo.lastReminderAt == null) return true;

      final nextReminderTime = todo.lastReminderAt!.add(
        Duration(minutes: todo.reminderIntervalMinutes),
      );

      return nextReminderTime.isBefore(oneHourFromNow);
    }).toList();
  }

  bool get isRunning => _isRunning;
}
