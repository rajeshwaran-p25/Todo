import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';

class SmartSuggestionsWidget extends StatefulWidget {
  const SmartSuggestionsWidget({super.key});

  @override
  State<SmartSuggestionsWidget> createState() => _SmartSuggestionsWidgetState();
}

class _SmartSuggestionsWidgetState extends State<SmartSuggestionsWidget> {
  List<Map<String, dynamic>> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    try {
      final suggestions = await context.read<TodoProvider>().getSmartSuggestions(limit: 3);
      if (mounted) {
        setState(() => _suggestions = suggestions);
      }
    } catch (e) {
      print('Error loading suggestions: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  Icons.lightbulb,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: AppConstants.smallPadding),
                Text(
                  'Smart Suggestions',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh suggestions',
                  onPressed: _loadSuggestions,
                ),
              ],
            ),
            const SizedBox(height: AppConstants.defaultPadding),

            if (_suggestions.isEmpty) ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppConstants.defaultPadding),
                  child: Text('No suggestions available yet. Complete some todos to get personalized recommendations!'),
                ),
              ),
            ] else ...[
              ..._suggestions.map((suggestion) => _buildSuggestionCard(suggestion)),
            ],

            const SizedBox(height: AppConstants.smallPadding),
            Center(
              child: TextButton.icon(
                onPressed: _loadSuggestions,
                icon: const Icon(Icons.refresh),
                label: const Text('Load More Suggestions'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionCard(Map<String, dynamic> suggestion) {
    final confidence = suggestion['confidence'] as double;
    final type = suggestion['type'] as String;

    return Card(
      margin: const EdgeInsets.only(bottom: AppConstants.smallPadding),
      child: InkWell(
        onTap: () => _handleSuggestionTap(suggestion),
        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.defaultPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _getSuggestionIcon(type),
                  const SizedBox(width: AppConstants.smallPadding),
                  Expanded(
                    child: Text(
                      suggestion['title'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                  _buildConfidenceIndicator(confidence),
                ],
              ),
              const SizedBox(height: AppConstants.smallPadding),
              Text(
                suggestion['description'] as String,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: AppConstants.smallPadding),
              Row(
                children: [
                  Text(
                    'Reason: ${suggestion['reason']}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _handleSuggestionTap(suggestion),
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _getSuggestionIcon(String type) {
    IconData icon;
    Color color;

    switch (type) {
      case 'recurring_due':
        icon = Icons.repeat;
        color = Colors.blue;
        break;
      case 'pattern_category':
        icon = Icons.category;
        color = Colors.green;
        break;
      case 'time_based':
      case 'optimal_time':
        icon = Icons.schedule;
        color = Colors.orange;
        break;
      case 'priority_focus':
        icon = Icons.priority_high;
        color = Colors.red;
        break;
      case 'task_batching':
        icon = Icons.group_work;
        color = Colors.purple;
        break;
      case 'morning_routine':
      case 'weekend_planning':
        icon = Icons.wb_sunny;
        color = Colors.amber;
        break;
      default:
        icon = Icons.lightbulb;
        color = Theme.of(context).colorScheme.primary;
    }

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _buildConfidenceIndicator(double confidence) {
    Color color;
    String label;

    if (confidence >= 0.8) {
      color = Colors.green;
      label = 'High';
    } else if (confidence >= 0.6) {
      color = Colors.orange;
      label = 'Medium';
    } else {
      color = Colors.grey;
      label = 'Low';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _handleSuggestionTap(Map<String, dynamic> suggestion) async {
    final type = suggestion['type'] as String;

    try {
      switch (type) {
        case 'recurring_due':
          // Create the next recurring instance
          if (suggestion['suggestedTodo'] != null) {
            await context.read<TodoProvider>().addTodo(suggestion['suggestedTodo']);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Recurring task created!')),
            );
          }
          break;

        case 'pattern_category':
          // Open todo creation with suggested category
          final category = suggestion['suggestedCategory'] as String?;
          if (category != null) {
            // This would open the add todo dialog with the category pre-filled
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Create a new task in "$category" category')),
            );
          }
          break;

        case 'optimal_time':
          // Suggest creating a task at the optimal time
          final hour = suggestion['suggestedHour'] as int?;
          if (hour != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Consider planning for ${hour}:00 - your most productive hour!')),
            );
          }
          break;

        default:
          // Generic suggestion handling
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(suggestion['title'] as String)),
          );
      }

      // Refresh suggestions after handling
      await _loadSuggestions();

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error applying suggestion: $e')),
      );
    }
  }
}
