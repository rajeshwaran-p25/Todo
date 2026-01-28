import '../models/todo.dart';
import '../database/database_helper.dart';

class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Get comprehensive analytics
  Future<Map<String, dynamic>> getComprehensiveAnalytics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final now = DateTime.now();
      final start = startDate ?? now.subtract(const Duration(days: 30));
      final end = endDate ?? now;

      final todos = await _databaseHelper.getAllTodos();
      final filteredTodos = todos.where((todo) {
        return todo.createdAt.isAfter(start) && todo.createdAt.isBefore(end);
      }).toList();

      return {
        'overview': await _getOverviewMetrics(filteredTodos),
        'productivity': await _getProductivityAnalytics(filteredTodos),
        'patterns': await _getUsagePatterns(filteredTodos),
        'predictions': await _getSmartPredictions(filteredTodos),
        'categories': await _getCategoryAnalytics(filteredTodos),
        'timeAnalysis': await _getTimeAnalytics(filteredTodos),
        'dateRange': {'start': start, 'end': end},
      };
    } catch (e) {
      print('Error getting comprehensive analytics: $e');
      return {};
    }
  }

  Future<Map<String, dynamic>> _getOverviewMetrics(List<Todo> todos) async {
    final totalTodos = todos.length;
    final completedTodos = todos.where((t) => t.isCompleted).length;
    final pendingTodos = totalTodos - completedTodos;
    final completionRate = totalTodos > 0 ? completedTodos / totalTodos : 0.0;

    final overdueTodos = todos.where((t) =>
      !t.isCompleted &&
      t.dueDate != null &&
      t.dueDate!.isBefore(DateTime.now())
    ).length;

    final todosWithReminders = todos.where((t) => t.reminderEnabled).length;
    final recurringTodos = todos.where((t) => t.isRecurring).length;

    return {
      'totalTodos': totalTodos,
      'completedTodos': completedTodos,
      'pendingTodos': pendingTodos,
      'completionRate': completionRate,
      'overdueTodos': overdueTodos,
      'todosWithReminders': todosWithReminders,
      'recurringTodos': recurringTodos,
    };
  }

  Future<Map<String, dynamic>> _getProductivityAnalytics(List<Todo> todos) async {
    final completedTodos = todos.where((t) => t.isCompleted).toList();

    // Completion time analysis
    final completionTimes = completedTodos.where((t) => t.completedAt != null).map((t) {
      return t.completedAt!.difference(t.createdAt).inHours;
    }).toList();

    final avgCompletionTime = completionTimes.isNotEmpty
        ? completionTimes.reduce((a, b) => a + b) / completionTimes.length
        : 0.0;

    // Daily productivity
    final dailyStats = <DateTime, int>{};
    for (final todo in completedTodos) {
      final day = DateTime(
        todo.completedAt?.year ?? todo.createdAt.year,
        todo.completedAt?.month ?? todo.createdAt.month,
        todo.completedAt?.day ?? todo.createdAt.day,
      );
      dailyStats[day] = (dailyStats[day] ?? 0) + 1;
    }

    // Most productive day of week
    final weekdayStats = List.filled(7, 0);
    for (final todo in completedTodos) {
      final weekday = todo.completedAt?.weekday ?? todo.createdAt.weekday;
      weekdayStats[weekday - 1]++;
    }

    final mostProductiveDay = weekdayStats.indexOf(weekdayStats.reduce((a, b) => a > b ? a : b)) + 1;

    return {
      'averageCompletionTimeHours': avgCompletionTime,
      'dailyCompletionStats': dailyStats,
      'mostProductiveWeekday': _getWeekdayName(mostProductiveDay),
      'weekdayDistribution': weekdayStats,
    };
  }

  Future<Map<String, dynamic>> _getUsagePatterns(List<Todo> todos) async {
    // Priority distribution
    final priorityStats = {
      'high': todos.where((t) => t.priority == TodoPriority.high).length,
      'medium': todos.where((t) => t.priority == TodoPriority.medium).length,
      'low': todos.where((t) => t.priority == TodoPriority.low).length,
    };

    // Category usage
    final categoryStats = <String, int>{};
    for (final todo in todos) {
      for (final category in todo.categories) {
        categoryStats[category] = (categoryStats[category] ?? 0) + 1;
      }
    }

    // Tag usage
    final tagStats = <String, int>{};
    for (final todo in todos) {
      for (final tag in todo.tags) {
        tagStats[tag] = (tagStats[tag] ?? 0) + 1;
      }
    }

    // Time of day creation patterns
    final hourStats = List.filled(24, 0);
    for (final todo in todos) {
      hourStats[todo.createdAt.hour]++;
    }

    return {
      'priorityDistribution': priorityStats,
      'topCategories': _getTopItems(categoryStats, 5),
      'topTags': _getTopItems(tagStats, 5),
      'creationHourDistribution': hourStats,
      'mostActiveHour': hourStats.indexOf(hourStats.reduce((a, b) => a > b ? a : b)),
    };
  }

  Future<Map<String, dynamic>> _getSmartPredictions(List<Todo> todos) async {
    final completedTodos = todos.where((t) => t.isCompleted).toList();

    // Predict completion time based on priority
    final completionTimesByPriority = {
      'high': <int>[],
      'medium': <int>[],
      'low': <int>[],
    };

    for (final todo in completedTodos) {
      if (todo.completedAt != null) {
        final hours = todo.completedAt!.difference(todo.createdAt).inHours;
        final priority = todo.priority.name;
        completionTimesByPriority[priority]?.add(hours);
      }
    }

    final predictions = <String, double>{};
    completionTimesByPriority.forEach((priority, times) {
      if (times.isNotEmpty) {
        final avg = times.reduce((a, b) => a + b) / times.length;
        predictions['predictedHoursFor${priority.capitalize()}'] = avg;
      }
    });

    // Suggest optimal creation times
    final successRatesByHour = <int, Map<String, int>>{};
    for (final todo in todos) {
      final hour = todo.createdAt.hour;
      successRatesByHour[hour] ??= {'total': 0, 'completed': 0};
      successRatesByHour[hour]!['total'] = successRatesByHour[hour]!['total']! + 1;
      if (todo.isCompleted) {
        successRatesByHour[hour]!['completed'] = successRatesByHour[hour]!['completed']! + 1;
      }
    }

    final bestHours = successRatesByHour.entries
        .where((entry) => entry.value['total']! >= 3) // At least 3 todos
        .map((entry) => {
          'hour': entry.key,
          'successRate': entry.value['completed']! / entry.value['total']!,
        })
        .toList()
        ..sort((a, b) => (b['successRate'] as double).compareTo(a['successRate'] as double));

    return {
      'completionTimePredictions': predictions,
      'bestCreationHours': bestHours.take(3).toList(),
      'suggestedPriorityForToday': _suggestPriorityForToday(todos),
    };
  }

  Future<Map<String, dynamic>> _getCategoryAnalytics(List<Todo> todos) async {
    final categoryPerformance = <String, Map<String, dynamic>>{};

    for (final todo in todos) {
      for (final category in todo.categories) {
        categoryPerformance[category] ??= {
          'total': 0,
          'completed': 0,
          'avgCompletionTime': 0,
          'priority': {'high': 0, 'medium': 0, 'low': 0},
        };

        categoryPerformance[category]!['total']++;
        if (todo.isCompleted) {
          categoryPerformance[category]!['completed']++;
        }

        final priority = todo.priority.name;
        categoryPerformance[category]!['priority'][priority]++;
      }
    }

    // Calculate completion rates and sort
    final sortedCategories = categoryPerformance.entries.map((entry) {
      final data = entry.value;
      final completionRate = data['total'] > 0 ? data['completed'] / data['total'] : 0.0;
      return {
        'category': entry.key,
        'completionRate': completionRate,
        'totalTasks': data['total'],
        'mostUsedPriority': _getMostUsedPriority(data['priority']),
      };
    }).toList()
      ..sort((a, b) => (b['completionRate'] as double).compareTo(a['completionRate'] as double));

    return {
      'categoryPerformance': sortedCategories,
      'mostSuccessfulCategory': sortedCategories.isNotEmpty ? sortedCategories.first['category'] : null,
    };
  }

  Future<Map<String, dynamic>> _getTimeAnalytics(List<Todo> todos) async {
    final completedTodos = todos.where((t) => t.isCompleted && t.completedAt != null).toList();

    if (completedTodos.isEmpty) {
      return {'insights': []};
    }

    final insights = <String>[];

    // Average completion time
    final avgCompletionTime = completedTodos
        .map((t) => t.completedAt!.difference(t.createdAt).inHours)
        .reduce((a, b) => a + b) / completedTodos.length;

    insights.add('Average completion time: ${avgCompletionTime.toStringAsFixed(1)} hours');

    // Fastest completion
    final fastest = completedTodos
        .map((t) => {'todo': t, 'hours': t.completedAt!.difference(t.createdAt).inHours})
        .reduce((a, b) => (a['hours'] as int) < (b['hours'] as int) ? a : b);

    final fastestTodo = fastest['todo'] as Todo;
    insights.add('Fastest completion: "${fastestTodo.title}" in ${fastest['hours']} hours');

    // Most productive day
    final dayStats = <int, int>{};
    for (final todo in completedTodos) {
      final day = todo.completedAt!.weekday;
      dayStats[day] = (dayStats[day] ?? 0) + 1;
    }

    final mostProductiveDay = dayStats.entries
        .reduce((a, b) => a.value > b.value ? a : b).key;

    insights.add('Most productive day: ${_getWeekdayName(mostProductiveDay)}');

    return {
      'insights': insights,
      'avgCompletionTime': avgCompletionTime,
      'mostProductiveWeekday': mostProductiveDay,
    };
  }

  String _getWeekdayName(int weekday) {
    const names = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return names[weekday - 1];
  }

  String _getMostUsedPriority(Map<String, int> priorityCounts) {
    return priorityCounts.entries
        .reduce((a, b) => a.value > b.value ? a : b).key;
  }

  List<Map<String, dynamic>> _getTopItems(Map<String, int> stats, int count) {
    return stats.entries
        .map((e) => {'item': e.key, 'count': e.value})
        .toList()
        ..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int))
        ..take(count);
  }

  String _suggestPriorityForToday(List<Todo> todos) {
    final today = DateTime.now().weekday;
    final todayCompleted = todos.where((t) =>
      t.isCompleted &&
      (t.completedAt?.weekday ?? t.createdAt.weekday) == today
    ).length;

    final avgCompleted = todos.where((t) => t.isCompleted).length / 7.0;

    if (todayCompleted > avgCompleted * 1.2) {
      return 'high'; // Having a productive day, suggest high priority
    } else if (todayCompleted < avgCompleted * 0.8) {
      return 'low'; // Slow day, suggest low priority
    } else {
      return 'medium'; // Normal day, suggest medium priority
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}
