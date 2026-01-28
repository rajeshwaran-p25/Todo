import '../models/todo.dart';
import '../database/database_helper.dart';

class SmartSuggestionsService {
  static final SmartSuggestionsService _instance = SmartSuggestionsService._internal();
  factory SmartSuggestionsService() => _instance;
  SmartSuggestionsService._internal();

  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Get smart suggestions for new todos
  Future<List<Map<String, dynamic>>> getSmartSuggestions({
    int limit = 5,
  }) async {
    final suggestions = <Map<String, dynamic>>[];

    try {
      final todos = await _databaseHelper.getAllTodos();

      // Suggestion 1: Recurring tasks that might be due
      final recurringSuggestions = await _getRecurringTaskSuggestions(todos);
      suggestions.addAll(recurringSuggestions);

      // Suggestion 2: Tasks similar to recently completed ones
      final patternSuggestions = await _getPatternBasedSuggestions(todos);
      suggestions.addAll(patternSuggestions);

      // Suggestion 3: Tasks based on time patterns
      final timeBasedSuggestions = await _getTimeBasedSuggestions(todos);
      suggestions.addAll(timeBasedSuggestions);

      // Suggestion 4: Priority optimization suggestions
      final prioritySuggestions = await _getPriorityOptimizationSuggestions(todos);
      suggestions.addAll(prioritySuggestions);

      // Suggestion 5: Productivity improvement suggestions
      final productivitySuggestions = await _getProductivitySuggestions(todos);
      suggestions.addAll(productivitySuggestions);

      // Sort by confidence score and limit results
      suggestions.sort((a, b) => (b['confidence'] as double).compareTo(a['confidence'] as double));
      return suggestions.take(limit).toList();

    } catch (e) {
      print('Error getting smart suggestions: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _getRecurringTaskSuggestions(List<Todo> todos) async {
    final suggestions = <Map<String, dynamic>>[];

    try {
      final recurringTodos = todos.where((t) => t.isRecurring).toList();

      for (final todo in recurringTodos) {
        final nextDueDate = todo.getNextOccurrence();
        if (nextDueDate != null && nextDueDate.isBefore(DateTime.now().add(const Duration(days: 7)))) {
          suggestions.add({
            'type': 'recurring_due',
            'title': 'Create next "${todo.title}"',
            'description': 'Based on your recurring task pattern',
            'suggestedTodo': todo.copyWith(
              id: null,
              dueDate: nextDueDate,
              isCompleted: false,
              createdAt: DateTime.now(),
            ),
            'confidence': 0.9,
            'reason': 'Recurring task due soon',
          });
        }
      }
    } catch (e) {
      print('Error getting recurring suggestions: $e');
    }

    return suggestions;
  }

  Future<List<Map<String, dynamic>>> _getPatternBasedSuggestions(List<Todo> todos) async {
    final suggestions = <Map<String, dynamic>>[];

    try {
      // Analyze recent completions to suggest similar tasks
      final recentCompleted = todos
          .where((t) => t.isCompleted && t.completedAt != null)
          .where((t) => t.completedAt!.isAfter(DateTime.now().subtract(const Duration(days: 7))))
          .toList();

      if (recentCompleted.length >= 2) {
        // Group by categories
        final categoryGroups = <String, List<Todo>>{};
        for (final todo in recentCompleted) {
          for (final category in todo.categories) {
            categoryGroups[category] ??= [];
            categoryGroups[category]!.add(todo);
          }
        }

        // Suggest tasks in popular categories
        for (final entry in categoryGroups.entries) {
          if (entry.value.length >= 2) {
            suggestions.add({
              'type': 'pattern_category',
              'title': 'Add another ${entry.key.toLowerCase()} task',
              'description': 'You\'ve been active in ${entry.key} recently',
              'suggestedCategory': entry.key,
              'confidence': 0.7,
              'reason': 'Following recent activity pattern',
            });
          }
        }
      }
    } catch (e) {
      print('Error getting pattern suggestions: $e');
    }

    return suggestions;
  }

  Future<List<Map<String, dynamic>>> _getTimeBasedSuggestions(List<Todo> todos) async {
    final suggestions = <Map<String, dynamic>>[];

    try {
      final now = DateTime.now();
      final currentHour = now.hour;

      // Analyze creation patterns by hour
      final hourlyStats = List<int>.filled(24, 0);
      for (final todo in todos) {
        hourlyStats[todo.createdAt.hour]++;
      }

      // Find most productive hours
      final maxTasks = hourlyStats.reduce((a, b) => a > b ? a : b);
      final productiveHours = <int>[];
      for (int i = 0; i < hourlyStats.length; i++) {
        if (hourlyStats[i] == maxTasks) {
          productiveHours.add(i);
        }
      }

      // Suggest creating tasks during productive hours
      if (productiveHours.isNotEmpty && !productiveHours.contains(currentHour)) {
        final nextProductiveHour = productiveHours.firstWhere(
          (hour) => hour > currentHour,
          orElse: () => productiveHours.first,
        );

        suggestions.add({
          'type': 'optimal_time',
          'title': 'Consider planning for ${nextProductiveHour}:00',
          'description': 'You\'re most productive during this hour',
          'suggestedHour': nextProductiveHour,
          'confidence': 0.6,
          'reason': 'Based on your activity patterns',
        });
      }

      // Weekend planning suggestion
      if (now.weekday == DateTime.friday && currentHour >= 17) {
        final pendingTodos = todos.where((t) => !t.isCompleted).length;
        if (pendingTodos > 0) {
          suggestions.add({
            'type': 'weekend_planning',
            'title': 'Plan weekend tasks',
            'description': 'You have $pendingTodos pending tasks',
            'confidence': 0.8,
            'reason': 'End of week planning reminder',
          });
        }
      }
    } catch (e) {
      print('Error getting time-based suggestions: $e');
    }

    return suggestions;
  }

  Future<List<Map<String, dynamic>>> _getPriorityOptimizationSuggestions(List<Todo> todos) async {
    final suggestions = <Map<String, dynamic>>[];

    try {
      // Check for overdue high-priority tasks
      final overdueHighPriority = todos.where((t) =>
        !t.isCompleted &&
        t.priority == TodoPriority.high &&
        t.dueDate != null &&
        t.dueDate!.isBefore(DateTime.now())
      ).length;

      if (overdueHighPriority > 0) {
        suggestions.add({
          'type': 'priority_focus',
          'title': 'Focus on $overdueHighPriority overdue high-priority tasks',
          'description': 'These tasks need immediate attention',
          'confidence': 0.95,
          'reason': 'Critical overdue items detected',
        });
      }

      // Suggest priority adjustments
      final lowPriorityWithDueDate = todos.where((t) =>
        !t.isCompleted &&
        t.priority == TodoPriority.low &&
        t.dueDate != null &&
        t.dueDate!.isBefore(DateTime.now().add(const Duration(days: 1)))
      ).toList();

      if (lowPriorityWithDueDate.isNotEmpty) {
        suggestions.add({
          'type': 'priority_adjustment',
          'title': 'Consider upgrading priority for urgent low-priority tasks',
          'description': '${lowPriorityWithDueDate.length} low-priority tasks are due soon',
          'confidence': 0.75,
          'reason': 'Urgent tasks may need higher priority',
        });
      }
    } catch (e) {
      print('Error getting priority suggestions: $e');
    }

    return suggestions;
  }

  Future<List<Map<String, dynamic>>> _getProductivitySuggestions(List<Todo> todos) async {
    final suggestions = <Map<String, dynamic>>[];

    try {
      // Analyze completion streaks
      final completedToday = todos.where((t) =>
        t.isCompleted &&
        t.completedAt != null &&
        _isToday(t.completedAt!)
      ).length;

      if (completedToday >= 5) {
        suggestions.add({
          'type': 'streak_motivation',
          'title': 'Great productivity streak!',
          'description': 'You\'ve completed $completedToday tasks today',
          'confidence': 0.8,
          'reason': 'Positive reinforcement for productivity',
        });
      }

      // Suggest breaks for long work sessions
      // This would need integration with time tracking service

      // Suggest task batching
      final pendingByCategory = <String, int>{};
      for (final todo in todos.where((t) => !t.isCompleted)) {
        for (final category in todo.categories) {
          pendingByCategory[category] = (pendingByCategory[category] ?? 0) + 1;
        }
      }

      final maxCategory = pendingByCategory.entries
          .reduce((a, b) => a.value > b.value ? a : b);

      if (maxCategory.value >= 3) {
        suggestions.add({
          'type': 'task_batching',
          'title': 'Batch ${maxCategory.key} tasks together',
          'description': 'You have ${maxCategory.value} pending ${maxCategory.key.toLowerCase()} tasks',
          'suggestedCategory': maxCategory.key,
          'confidence': 0.65,
          'reason': 'Task batching can improve efficiency',
        });
      }
    } catch (e) {
      print('Error getting productivity suggestions: $e');
    }

    return suggestions;
  }

  // Get context-aware suggestions for current situation
  Future<List<Map<String, dynamic>>> getContextAwareSuggestions() async {
    final suggestions = <Map<String, dynamic>>[];

    try {
      final todos = await _databaseHelper.getAllTodos();
      final now = DateTime.now();

      // Morning routine suggestions
      if (now.hour >= 6 && now.hour <= 10) {
        final morningTasks = todos.where((t) =>
          !t.isCompleted &&
          t.categories.any((c) => c.toLowerCase().contains('morning') || c.toLowerCase().contains('routine'))
        ).toList();

        if (morningTasks.isEmpty) {
          suggestions.add({
            'type': 'morning_routine',
            'title': 'Start your morning routine',
            'description': 'Consider adding morning routine tasks',
            'suggestedCategories': ['Morning', 'Routine'],
            'confidence': 0.7,
            'reason': 'Optimal time for morning activities',
          });
        }
      }

      // End of day review
      if (now.hour >= 17 && now.hour <= 22) {
        final completedToday = todos.where((t) =>
          t.isCompleted &&
          t.completedAt != null &&
          _isToday(t.completedAt!)
        ).length;

        suggestions.add({
          'type': 'end_of_day_review',
          'title': 'Review your day',
          'description': 'You completed $completedToday tasks today',
          'confidence': 0.6,
          'reason': 'Daily progress reflection',
        });
      }

      // Weekend planning
      if (now.weekday == DateTime.saturday && now.hour >= 9 && now.hour <= 12) {
        suggestions.add({
          'type': 'weekend_planning',
          'title': 'Plan your weekend',
          'description': 'Organize tasks for the weekend ahead',
          'confidence': 0.7,
          'reason': 'Optimal weekend planning time',
        });
      }

    } catch (e) {
      print('Error getting context-aware suggestions: $e');
    }

    return suggestions;
  }

  // Get personalized recommendations based on user behavior
  Future<List<Map<String, dynamic>>> getPersonalizedRecommendations() async {
    final recommendations = <Map<String, dynamic>>[];

    try {
      final todos = await _databaseHelper.getAllTodos();

      // Analyze preferred working hours
      final completionHours = <int, int>{};
      for (final todo in todos.where((t) => t.isCompleted && t.completedAt != null)) {
        final hour = todo.completedAt!.hour;
        completionHours[hour] = (completionHours[hour] ?? 0) + 1;
      }

      if (completionHours.isNotEmpty) {
        final bestHour = completionHours.entries
            .reduce((a, b) => a.value > b.value ? a : b).key;

        recommendations.add({
          'type': 'work_hour_preference',
          'title': 'You work best at ${bestHour}:00',
          'description': 'Schedule important tasks during this hour',
          'preferredHour': bestHour,
          'confidence': 0.8,
        });
      }

      // Analyze task size preferences
      final shortTasks = todos.where((t) => t.actualDuration.inMinutes <= 30).length;
      final longTasks = todos.where((t) => t.actualDuration.inMinutes > 120).length;
      final totalTasks = todos.length;

      if (totalTasks > 10) {
        final shortTaskRatio = shortTasks / totalTasks;
        if (shortTaskRatio > 0.7) {
          recommendations.add({
            'type': 'task_size_preference',
            'title': 'You prefer shorter tasks',
            'description': 'Consider breaking large tasks into smaller ones',
            'preference': 'short',
            'confidence': 0.75,
          });
        } else if (longTasks / totalTasks > 0.3) {
          recommendations.add({
            'type': 'task_size_preference',
            'title': 'You handle complex tasks well',
            'description': 'You can take on larger, more complex projects',
            'preference': 'long',
            'confidence': 0.75,
          });
        }
      }

    } catch (e) {
      print('Error getting personalized recommendations: $e');
    }

    return recommendations;
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }
}
