import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/todo.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';

class StatsCard extends StatefulWidget {
  const StatsCard({super.key});

  @override
  State<StatsCard> createState() => _StatsCardState();
}

class _StatsCardState extends State<StatsCard> {
  @override
  void initState() {
    super.initState();
    // Stats will be calculated in the Consumer builder
  }


  Map<String, dynamic> _calculateStats(TodoProvider provider) {
    final todos = provider.todos;

    final completed = todos.where((todo) => todo.isCompleted).length;
    final pending = todos.where((todo) => !todo.isCompleted).length;
    final withReminders = todos.where((todo) => todo.reminderEnabled && !todo.isCompleted).length;

    // Priority counts for pending todos only
    final pendingTodos = todos.where((todo) => !todo.isCompleted);
    final highPriority = pendingTodos.where((todo) => todo.priority == TodoPriority.high).length;
    final mediumPriority = pendingTodos.where((todo) => todo.priority == TodoPriority.medium).length;
    final lowPriority = pendingTodos.where((todo) => todo.priority == TodoPriority.low).length;

    return {
      'total': todos.length,
      'completed': completed,
      'pending': pending,
      'withReminders': withReminders,
      'highPriority': highPriority,
      'mediumPriority': mediumPriority,
      'lowPriority': lowPriority,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TodoProvider>(
      builder: (context, provider, child) {
        // Calculate stats from the current provider state
        final stats = _calculateStats(provider);
        return Card(
      elevation: AppConstants.elevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem(
              'Total',
              stats['total'] ?? 0,
              Icons.assignment,
              AppColors.primary,
            ),
            _buildStatItem(
              'Pending',
              stats['pending'] ?? 0,
              Icons.pending,
              AppColors.pendingColor,
            ),
            _buildStatItem(
              'Completed',
              stats['completed'] ?? 0,
              Icons.check_circle,
              AppColors.completedColor,
            ),
            _buildStatItem(
              'Reminders',
              stats['withReminders'] ?? 0,
              Icons.notifications_active,
              AppColors.reminderColor,
            ),
          ],
        ),
      ),
    );
      },
    );
  }

  Widget _buildStatItem(String label, int value, IconData icon, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: color,
          size: 24,
        ),
        const SizedBox(height: 4),
        Text(
          value.toString(),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
