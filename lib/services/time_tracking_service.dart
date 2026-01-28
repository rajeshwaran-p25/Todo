import 'dart:async';
import '../models/todo.dart';
import '../database/database_helper.dart';

class TimeTrackingService {
  static final TimeTrackingService _instance = TimeTrackingService._internal();
  factory TimeTrackingService() => _instance;
  TimeTrackingService._internal();

  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Active work sessions (todoId -> start time)
  final Map<String, DateTime> _activeSessions = {};
  Timer? _updateTimer;

  // Start work on a todo
  Future<bool> startWork(String todoId) async {
    try {
      final todo = await _databaseHelper.getTodo(todoId);
      if (todo == null) return false;

      final now = DateTime.now();

      // If already working on this todo, just return
      if (_activeSessions.containsKey(todoId)) {
        return true;
      }

      // Stop any other active sessions
      await stopAllWork();

      // Start new session
      _activeSessions[todoId] = now;

      // Update todo in database
      final updatedTodo = todo.copyWith(
        startedAt: now,
        completedAt: null, // Clear completed time if restarting work
      );
      await _databaseHelper.updateTodo(updatedTodo);

      // Start periodic updates
      _startUpdateTimer();

      return true;
    } catch (e) {
      print('Error starting work: $e');
      return false;
    }
  }

  // Stop work on a todo
  Future<bool> stopWork(String todoId) async {
    try {
      final startTime = _activeSessions[todoId];
      if (startTime == null) return false;

      final now = DateTime.now();
      final sessionDuration = now.difference(startTime);

      // Remove from active sessions
      _activeSessions.remove(todoId);

      // Update todo in database
      final todo = await _databaseHelper.getTodo(todoId);
      if (todo != null) {
        final newActualDuration = todo.actualDuration + sessionDuration;
        final updatedTodo = todo.copyWith(
          actualDuration: newActualDuration,
          completedAt: todo.isCompleted ? todo.completedAt ?? now : null,
        );
        await _databaseHelper.updateTodo(updatedTodo);
      }

      // Stop timer if no active sessions
      if (_activeSessions.isEmpty) {
        _updateTimer?.cancel();
        _updateTimer = null;
      }

      return true;
    } catch (e) {
      print('Error stopping work: $e');
      return false;
    }
  }

  // Stop all active work sessions
  Future<void> stopAllWork() async {
    final activeTodoIds = List.from(_activeSessions.keys);
    for (final todoId in activeTodoIds) {
      await stopWork(todoId);
    }
  }

  // Get active work session
  Map<String, DateTime>? getActiveSession(String todoId) {
    final startTime = _activeSessions[todoId];
    if (startTime != null) {
      return {todoId: startTime};
    }
    return null;
  }

  // Get all active sessions
  Map<String, DateTime> getAllActiveSessions() {
    return Map.from(_activeSessions);
  }

  // Get session duration for a todo
  Duration getCurrentSessionDuration(String todoId) {
    final startTime = _activeSessions[todoId];
    if (startTime != null) {
      return DateTime.now().difference(startTime);
    }
    return Duration.zero;
  }

  // Mark todo as completed and stop work
  Future<bool> completeTodo(String todoId) async {
    try {
      await stopWork(todoId);

      final todo = await _databaseHelper.getTodo(todoId);
      if (todo != null) {
        final now = DateTime.now();
        final updatedTodo = todo.copyWith(
          isCompleted: true,
          completedAt: now,
        );
        await _databaseHelper.updateTodo(updatedTodo);
        return true;
      }
      return false;
    } catch (e) {
      print('Error completing todo: $e');
      return false;
    }
  }

  // Get productivity metrics
  Future<Map<String, dynamic>> getProductivityMetrics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final now = DateTime.now();
      final start = startDate ?? now.subtract(const Duration(days: 30));
      final end = endDate ?? now;

      // Get all completed todos in date range
      final completedTodos = await _databaseHelper.getFilteredTodos(
        isCompleted: true,
        startDate: start,
        endDate: end,
      );

      // Calculate metrics
      final totalCompleted = completedTodos.length;
      final totalTimeSpent = completedTodos.fold<Duration>(
        Duration.zero,
        (sum, todo) => sum + todo.actualDuration,
      );

      final averageTimePerTask = totalCompleted > 0
          ? totalTimeSpent.inMinutes / totalCompleted
          : 0;

      // Group by day
      final dailyStats = <DateTime, Map<String, dynamic>>{};
      for (final todo in completedTodos) {
        final day = DateTime(
          todo.completedAt?.year ?? todo.createdAt.year,
          todo.completedAt?.month ?? todo.createdAt.month,
          todo.completedAt?.day ?? todo.createdAt.day,
        );

        dailyStats[day] ??= {
          'completed': 0,
          'timeSpent': Duration.zero,
        };

        dailyStats[day]!['completed']++;
        dailyStats[day]!['timeSpent'] += todo.actualDuration;
      }

      return {
        'totalCompleted': totalCompleted,
        'totalTimeSpent': totalTimeSpent,
        'averageTimePerTask': Duration(minutes: averageTimePerTask.round()),
        'dailyStats': dailyStats,
        'dateRange': {'start': start, 'end': end},
      };
    } catch (e) {
      print('Error getting productivity metrics: $e');
      return {};
    }
  }

  // Get time estimates accuracy
  Future<Map<String, dynamic>> getTimeEstimatesAccuracy() async {
    try {
      final allTodos = await _databaseHelper.getAllTodos();

      final todosWithEstimates = allTodos.where((todo) =>
        todo.estimatedDuration != null &&
        todo.actualDuration > Duration.zero
      ).toList();

      if (todosWithEstimates.isEmpty) {
        return {
          'totalTasks': 0,
          'accurateEstimates': 0,
          'overestimated': 0,
          'underestimated': 0,
          'accuracyRate': 0.0,
        };
      }

      int accurate = 0;
      int overestimated = 0;
      int underestimated = 0;

      for (final todo in todosWithEstimates) {
        final estimate = todo.estimatedDuration!.inMinutes;
        final actual = todo.actualDuration.inMinutes;
        final ratio = actual / estimate;

        if (ratio >= 0.8 && ratio <= 1.25) {
          accurate++;
        } else if (ratio > 1.25) {
          overestimated++;
        } else {
          underestimated++;
        }
      }

      return {
        'totalTasks': todosWithEstimates.length,
        'accurateEstimates': accurate,
        'overestimated': overestimated,
        'underestimated': underestimated,
        'accuracyRate': accurate / todosWithEstimates.length,
      };
    } catch (e) {
      print('Error getting time estimates accuracy: $e');
      return {};
    }
  }

  void _startUpdateTimer() {
    _updateTimer ??= Timer.periodic(const Duration(seconds: 30), (_) {
      // Periodic updates can be added here if needed
      // For example, auto-saving work sessions
    });
  }

  // Cleanup resources
  void dispose() {
    _updateTimer?.cancel();
    stopAllWork();
  }
}
