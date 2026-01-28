import 'package:flutter/material.dart';

// App Constants
class AppConstants {
  static const String appName = 'Todo App';
  static const String appVersion = '1.0.0';

  // Database
  static const String databaseName = 'todo_app.db';
  static const int databaseVersion = 1;

  // Reminder intervals (in minutes)
  static const List<int> reminderIntervals = [5, 10, 15, 30, 60, 120, 240, 480]; // 5min to 8 hours

  // Default reminder interval
  static const int defaultReminderInterval = 30; // 30 minutes

  // UI Constants
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;

  static const double borderRadius = 12.0;
  static const double smallBorderRadius = 8.0;

  static const double elevation = 4.0;
}

// Color scheme
class AppColors {
  static const Color primary = Color(0xFF1976D2);
  static const Color primaryDark = Color(0xFF1565C0);
  static const Color accent = Color(0xFFFF9800);

  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Colors.white;
  static const Color error = Color(0xFFD32F2F);

  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);

  static const Color completedColor = Color(0xFF4CAF50);
  static const Color pendingColor = Color(0xFFFF9800);
  static const Color reminderColor = Color(0xFF2196F3);
}

// String constants
class AppStrings {
  static const String addTodo = 'Add Todo';
  static const String editTodo = 'Edit Todo';
  static const String deleteTodo = 'Delete Todo';
  static const String markComplete = 'Mark Complete';
  static const String markIncomplete = 'Mark Incomplete';
  static const String save = 'Save';
  static const String cancel = 'Cancel';
  static const String confirm = 'Confirm';

  static const String titleHint = 'Enter todo title...';
  static const String descriptionHint = 'Enter description (optional)...';

  static const String noTodos = 'No todos yet';
  static const String noPendingTodos = 'No pending todos';
  static const String noCompletedTodos = 'No completed todos';

  static const String reminderEnabled = 'Enable Reminder';
  static const String reminderInterval = 'Reminder Interval';
  static const String dueDate = 'Due Date';

  static const String deleteCompleted = 'Delete All Completed';
  static const String deleteConfirmation = 'Are you sure you want to delete all completed todos?';

  static const String minutes = 'minutes';
  static const String hours = 'hours';
}

// Notification constants
class NotificationConstants {
  static const String channelId = 'todo_reminders';
  static const String channelName = 'Todo Reminders';
  static const String channelDescription = 'Reminders for pending todos';

  static const String reminderTitle = 'Todo Reminder';
}

// Date formatters
class DateFormats {
  static const String displayFormat = 'MMM dd, yyyy hh:mm a';
  static const String dateOnlyFormat = 'MMM dd, yyyy';
  static const String timeOnlyFormat = 'hh:mm a';
}
