import 'package:intl/intl.dart';
import 'constants.dart';

class DateTimeHelpers {
  static final DateFormat _displayFormat = DateFormat(DateFormats.displayFormat);
  static final DateFormat _dateOnlyFormat = DateFormat(DateFormats.dateOnlyFormat);
  static final DateFormat _timeOnlyFormat = DateFormat(DateFormats.timeOnlyFormat);

  static String formatDateTime(DateTime dateTime) {
    return _displayFormat.format(dateTime);
  }

  static String formatDate(DateTime dateTime) {
    return _dateOnlyFormat.format(dateTime);
  }

  static String formatTime(DateTime dateTime) {
    return _timeOnlyFormat.format(dateTime);
  }

  static String getRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  static String getTimeUntil(DateTime futureDate) {
    final now = DateTime.now();
    final difference = futureDate.difference(now);

    if (difference.isNegative) {
      return 'Overdue';
    }

    if (difference.inDays > 0) {
      return '${difference.inDays}d left';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h left';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m left';
    } else {
      return 'Due now';
    }
  }

  static bool isOverdue(DateTime dateTime) {
    return dateTime.isBefore(DateTime.now());
  }
}

class StringHelpers {
  static String capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  static String truncate(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }

  static String formatReminderInterval(int minutes) {
    if (minutes < 60) {
      return '$minutes ${AppStrings.minutes}';
    } else {
      final hours = minutes ~/ 60;
      final remainingMinutes = minutes % 60;

      if (remainingMinutes == 0) {
        return '$hours ${AppStrings.hours}';
      } else {
        return '$hours.${remainingMinutes}h';
      }
    }
  }
}

class ValidationHelpers {
  static String? validateTodoTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Title cannot be empty';
    }
    if (value.trim().length < 2) {
      return 'Title must be at least 2 characters';
    }
    return null;
  }

  static String? validateReminderInterval(int? value) {
    if (value == null || value < 1) {
      return 'Interval must be at least 1 minute';
    }
    if (value > 1440) { // 24 hours
      return 'Interval cannot exceed 24 hours';
    }
    return null;
  }
}
