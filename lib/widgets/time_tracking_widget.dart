import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/todo.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';

class TimeTrackingWidget extends StatefulWidget {
  final Todo? selectedTodo;

  const TimeTrackingWidget({super.key, this.selectedTodo});

  @override
  State<TimeTrackingWidget> createState() => _TimeTrackingWidgetState();
}

class _TimeTrackingWidgetState extends State<TimeTrackingWidget> {
  Timer? _updateTimer;

  @override
  void initState() {
    super.initState();
    _startUpdateTimer();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  void _startUpdateTimer() {
    _updateTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {}); // Trigger rebuild to update time display
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TodoProvider>(
      builder: (context, provider, child) {
        return FutureBuilder<Map<String, DateTime>>(
          future: provider.getActiveWorkSessions(),
          builder: (context, snapshot) {
            final activeSessions = snapshot.data ?? {};
            final isTracking = activeSessions.isNotEmpty;

            return Card(
              margin: const EdgeInsets.all(AppConstants.defaultPadding),
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.defaultPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isTracking ? Icons.timer : Icons.timer_off,
                          color: isTracking ? Colors.green : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppConstants.smallPadding),
                        Text(
                          'Time Tracking',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isTracking
                                ? Colors.green.withOpacity(0.1)
                                : Theme.of(context).colorScheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isTracking ? 'Active' : 'Ready',
                            style: TextStyle(
                              color: isTracking ? Colors.green : Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.defaultPadding),

                    if (isTracking) ...[
                      // Active session display
                      ...activeSessions.entries.map((entry) {
                        final todoId = entry.key;
                        final startTime = entry.value;
                        final duration = DateTime.now().difference(startTime);

                        return Container(
                          padding: const EdgeInsets.all(AppConstants.smallPadding),
                          margin: const EdgeInsets.only(bottom: AppConstants.smallPadding),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                            border: Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Working on task',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    Text(
                                      _formatDuration(duration),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: () => provider.stopWork(todoId),
                                icon: const Icon(Icons.stop, size: 16),
                                label: const Text('Stop'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ] else ...[
                      // No active session
                      Text(
                        'No active work session',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppConstants.smallPadding),
                    ],

                    // Start work button (if todo is selected)
                    if (widget.selectedTodo != null && !isTracking) ...[
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => provider.startWork(widget.selectedTodo!.id),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Start Working'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],

                    // Productivity stats
                    const SizedBox(height: AppConstants.defaultPadding),
                    const Divider(),
                    const SizedBox(height: AppConstants.smallPadding),

                    FutureBuilder<Map<String, dynamic>>(
                      future: provider.getProductivityMetrics(),
                      builder: (context, snapshot) {
                        if (snapshot.hasData) {
                          final metrics = snapshot.data!;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Today\'s Productivity',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: AppConstants.smallPadding),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _buildMetricItem(
                                    context,
                                    '${metrics['totalCompleted'] ?? 0}',
                                    'Tasks Done',
                                  ),
                                  _buildMetricItem(
                                    context,
                                    _formatDuration(Duration(minutes: (metrics['totalTimeSpent']?.inMinutes ?? 0))),
                                    'Time Spent',
                                  ),
                                  _buildMetricItem(
                                    context,
                                    '${metrics['averageTimePerTask']?.inMinutes ?? 0}m',
                                    'Avg/Task',
                                  ),
                                ],
                              ),
                            ],
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMetricItem(BuildContext context, String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
  }
}
