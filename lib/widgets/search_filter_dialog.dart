import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/todo.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';

class SearchFilterDialog extends StatefulWidget {
  final Function(List<Todo>) onFiltered;

  const SearchFilterDialog({super.key, required this.onFiltered});

  @override
  State<SearchFilterDialog> createState() => _SearchFilterDialogState();
}

class _SearchFilterDialogState extends State<SearchFilterDialog> {
  final _searchController = TextEditingController();
  final List<String> _selectedCategories = [];
  final List<String> _selectedTags = [];
  TodoPriority? _selectedPriority;
  bool? _isCompleted;
  bool? _hasReminders;
  bool? _hasDueDate;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodoProvider>();
    final allCategories = provider.getAllCategories();
    final allTags = provider.getAllTags();

    return AlertDialog(
      title: const Text('Search & Filter'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search text field
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Search',
                hintText: 'Search in title, description, categories, tags...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: AppConstants.defaultPadding),

            // Categories filter
            if (allCategories.isNotEmpty) ...[
              const Text('Categories', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: AppConstants.smallPadding),
              Wrap(
                spacing: AppConstants.smallPadding,
                runSpacing: AppConstants.smallPadding,
                children: allCategories.map((category) {
                  final isSelected = _selectedCategories.contains(category);
                  return FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedCategories.add(category);
                        } else {
                          _selectedCategories.remove(category);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppConstants.defaultPadding),
            ],

            // Tags filter
            if (allTags.isNotEmpty) ...[
              const Text('Tags', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: AppConstants.smallPadding),
              Wrap(
                spacing: AppConstants.smallPadding,
                runSpacing: AppConstants.smallPadding,
                children: allTags.map((tag) {
                  final isSelected = _selectedTags.contains(tag);
                  return FilterChip(
                    label: Text(tag),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedTags.add(tag);
                        } else {
                          _selectedTags.remove(tag);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppConstants.defaultPadding),
            ],

            // Priority filter
            const Text('Priority', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: AppConstants.smallPadding),
            Row(
              children: [
                const Text('Any'),
                Radio<TodoPriority?>(
                  value: null,
                  groupValue: _selectedPriority,
                  onChanged: (value) => setState(() => _selectedPriority = value),
                ),
                const SizedBox(width: AppConstants.defaultPadding),
                ...TodoPriority.values.map((priority) {
                  return Row(
                    children: [
                      Text(_getPriorityDisplayName(priority)),
                      Radio<TodoPriority?>(
                        value: priority,
                        groupValue: _selectedPriority,
                        onChanged: (value) => setState(() => _selectedPriority = value),
                      ),
                      const SizedBox(width: AppConstants.smallPadding),
                    ],
                  );
                }),
              ],
            ),

            const SizedBox(height: AppConstants.defaultPadding),

            // Status filters
            const Text('Status', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: AppConstants.smallPadding),
            Column(
              children: [
                CheckboxListTile(
                  title: const Text('Has due date'),
                  value: _hasDueDate ?? false,
                  onChanged: (value) => setState(() => _hasDueDate = value == true ? value : null),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
                CheckboxListTile(
                  title: const Text('Has reminders'),
                  value: _hasReminders ?? false,
                  onChanged: (value) => setState(() => _hasReminders = value == true ? value : null),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
                CheckboxListTile(
                  title: const Text('Completed'),
                  value: _isCompleted ?? false,
                  onChanged: (value) => setState(() => _isCompleted = value == true ? value : null),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _clearFilters,
          child: const Text('Clear All'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _applyFilters,
          child: const Text('Apply'),
        ),
      ],
    );
  }

  String _getPriorityDisplayName(TodoPriority priority) {
    switch (priority) {
      case TodoPriority.low:
        return 'Low';
      case TodoPriority.medium:
        return 'Medium';
      case TodoPriority.high:
        return 'High';
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedCategories.clear();
      _selectedTags.clear();
      _selectedPriority = null;
      _isCompleted = null;
      _hasReminders = null;
      _hasDueDate = null;
    });
  }

  void _applyFilters() {
    final provider = context.read<TodoProvider>();
    final filteredTodos = provider.searchAndFilterTodos(
      query: _searchController.text,
      categories: _selectedCategories.isNotEmpty ? _selectedCategories : null,
      tags: _selectedTags.isNotEmpty ? _selectedTags : null,
      priority: _selectedPriority,
      isCompleted: _isCompleted,
      hasReminders: _hasReminders,
      hasDueDate: _hasDueDate,
    );

    widget.onFiltered(filteredTodos);
    Navigator.of(context).pop();
  }
}
