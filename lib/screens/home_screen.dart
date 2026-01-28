import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/todo_provider.dart';
import '../providers/theme_provider.dart';
import '../models/todo.dart';
import '../screens/calendar_settings_screen.dart';
import '../widgets/todo_list_item.dart';
import '../widgets/add_todo_dialog.dart';
import '../widgets/theme_settings_dialog.dart';
import '../widgets/search_filter_dialog.dart';
import '../widgets/backup_restore_dialog.dart';
import '../widgets/time_tracking_widget.dart';
import '../widgets/voice_input_widget.dart';
import '../widgets/smart_suggestions_widget.dart';
import '../widgets/templates_widget.dart';
import '../widgets/analytics_widget.dart';
import '../widgets/calendar_integration_widget.dart';
import '../widgets/home_calendar_widget.dart';
import '../widgets/enhanced_calendar_view.dart';
import '../widgets/offline_sync_status.dart';
import '../widgets/stats_card.dart';
import '../widgets/voice_input_button.dart';
import '../services/keyboard_shortcuts_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  final KeyboardShortcutsService _keyboardShortcuts = KeyboardShortcutsService();
  List<Todo>? _filteredTodos;
  bool _isSearchActive = false;
  Todo? _selectedTodo;

  // Action classes for keyboard shortcuts
  late final AddTodoAction _addTodoAction;
  late final OpenThemeSettingsAction _openThemeSettingsAction;
  late final DeleteCompletedAction _deleteCompletedAction;
  late final CheckRemindersAction _checkRemindersAction;
  late final EditTodoAction _editTodoAction;
  late final ToggleTodoAction _toggleTodoAction;
  late final DeleteTodoAction _deleteTodoAction;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this, initialIndex: 1); // Default to Pending tab
    _setupKeyboardShortcuts();
    _initializeActions();
  }

  void _initializeActions() {
    _addTodoAction = AddTodoAction(() => _showAddTodoDialog(context));
    _openThemeSettingsAction = OpenThemeSettingsAction(() => _showThemeSettingsDialog(context));
    _deleteCompletedAction = DeleteCompletedAction(() => _showDeleteCompletedDialog(context));
    _checkRemindersAction = CheckRemindersAction(() => context.read<TodoProvider>().checkReminders());
    _editTodoAction = EditTodoAction(() {
      if (_selectedTodo != null) {
        _showEditTodoDialog(context, _selectedTodo!);
      }
    });
    _toggleTodoAction = ToggleTodoAction(() {
      if (_selectedTodo != null) {
        context.read<TodoProvider>().toggleTodoCompletion(_selectedTodo!.id);
      }
    });
    _deleteTodoAction = DeleteTodoAction(() {
      if (_selectedTodo != null) {
        _showDeleteTodoDialog(context, _selectedTodo!);
      }
    });
  }

  void _setupKeyboardShortcuts() {
    _keyboardShortcuts.onAddTodo = () => _showAddTodoDialog(context);
    _keyboardShortcuts.onOpenThemeSettings = () => _showThemeSettingsDialog(context);
    _keyboardShortcuts.onDeleteCompleted = () => _showDeleteCompletedDialog(context);
    _keyboardShortcuts.onCheckReminders = () => context.read<TodoProvider>().checkReminders();
    _keyboardShortcuts.onEditTodo = (todo) => _showEditTodoDialog(context, todo);
    _keyboardShortcuts.onToggleTodo = (id) => context.read<TodoProvider>().toggleTodoCompletion(id);
    _keyboardShortcuts.onDeleteTodo = (id) => _showDeleteTodoDialog(context, context.read<TodoProvider>().todos.firstWhere((t) => t.id == id));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Update keyboard shortcuts with current selected todo
    _keyboardShortcuts.setSelectedTodo(_selectedTodo);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: _keyboardShortcuts.shortcuts,
      child: Actions(
        actions: {
          AddTodoIntent: _addTodoAction,
          OpenThemeSettingsIntent: _openThemeSettingsAction,
          DeleteCompletedIntent: _deleteCompletedAction,
          CheckRemindersIntent: _checkRemindersAction,
          EditTodoIntent: _editTodoAction,
          ToggleTodoIntent: _toggleTodoAction,
          DeleteTodoIntent: _deleteTodoAction,
        },
        child: Scaffold(
      appBar: AppBar(
        title: Text(AppConstants.appName),
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'All', icon: Icon(Icons.list)),
            Tab(text: 'Pending', icon: Icon(Icons.pending)),
            Tab(text: 'Completed', icon: Icon(Icons.check_circle)),
            Tab(text: 'Calendar', icon: Icon(Icons.calendar_month)),
          ],
        ),
                actions: [
          const OfflineSyncStatus(),
          if (_isSearchActive) ...[
            IconButton(
              icon: const Icon(Icons.clear),
              tooltip: 'Clear Search',
              onPressed: _clearSearch,
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: 'Search & Filter',
              onPressed: () => _showSearchFilterDialog(context),
            ),
          ],
          PopupMenuButton<String>(
            icon: const Icon(Icons.build),
            tooltip: 'Tools & Features',
            onSelected: _handleToolsMenuSelection,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'backup',
                child: Text('Backup & Restore'),
              ),
              const PopupMenuItem(
                value: 'templates',
                child: Text('Templates'),
              ),
              const PopupMenuItem(
                value: 'voice',
                child: Text('Voice Input'),
              ),
              const PopupMenuItem(
                value: 'calendar',
                child: Text('Calendar Integration'),
              ),
              const PopupMenuItem(
                value: 'suggestions',
                child: Text('Smart Suggestions'),
              ),
              const PopupMenuItem(
                value: 'time_tracking',
                child: Text('Time Tracking'),
              ),
              const PopupMenuItem(
                value: 'analytics',
                child: Text('Analytics'),
              ),
            ],
          ),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return IconButton(
                icon: Icon(_getThemeIcon(themeProvider.themeModeOption)),
                tooltip: 'Theme Settings',
                onPressed: () => _showThemeSettingsDialog(context),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: AppStrings.deleteCompleted,
            onPressed: () => _showDeleteCompletedDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Check Reminders',
            onPressed: () => context.read<TodoProvider>().checkReminders(),
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTodoListWithStats(TodoFilter.all),
          _buildTodoListWithStats(TodoFilter.pending),
          _buildTodoListWithStats(TodoFilter.completed),
          _buildCalendarTab(),
        ],
      ),
                floatingActionButton: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const VoiceInputButton(),
                    const SizedBox(height: AppConstants.smallPadding),
                    FloatingActionButton.extended(
                      onPressed: () => _showAddTodoDialog(context),
                      icon: const Icon(Icons.add),
                      label: const Text(AppStrings.addTodo),
                      elevation: AppConstants.elevation,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildTodoList(TodoFilter filter) {
    return Consumer<TodoProvider>(
      builder: (context, provider, child) {
        final todos = _getFilteredTodos(provider, filter);

        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (todos.isEmpty) {
          return _buildEmptyState(filter);
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.defaultPadding),
          itemCount: todos.length,
          itemBuilder: (context, index) {
            final todo = todos[index];
            return TodoListItem(
              todo: todo,
              onToggle: () => provider.toggleTodoCompletion(todo.id),
              onEdit: () => _showEditTodoDialog(context, todo),
              onDelete: () => _showDeleteTodoDialog(context, todo),
              isSelected: _selectedTodo?.id == todo.id,
              onTap: () => setState(() => _selectedTodo = todo),
            );
          },
        );
      },
    );
  }

  List<Todo> _getFilteredTodos(TodoProvider provider, TodoFilter filter) {
    // Use filtered todos if search is active, otherwise use all todos
    final todos = _filteredTodos ?? provider.todos;

    switch (filter) {
      case TodoFilter.all:
        return todos;
      case TodoFilter.pending:
        return todos.where((todo) => !todo.isCompleted).toList();
      case TodoFilter.completed:
        return todos.where((todo) => todo.isCompleted).toList();
    }
  }

  Widget _buildTodoListWithStats(TodoFilter filter) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(AppConstants.defaultPadding),
          child: StatsCard(),
        ),
        Expanded(
          child: _buildTodoList(filter),
        ),
      ],
    );
  }

  Widget _buildCalendarTab() {
    return const EnhancedCalendarView();
  }

  Widget _buildEmptyState(TodoFilter filter) {
    String message;
    IconData icon;

    switch (filter) {
      case TodoFilter.all:
        message = AppStrings.noTodos;
        icon = Icons.task_outlined;
        break;
      case TodoFilter.pending:
        message = AppStrings.noPendingTodos;
        icon = Icons.pending_outlined;
        break;
      case TodoFilter.completed:
        message = AppStrings.noCompletedTodos;
        icon = Icons.check_circle_outlined;
        break;
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: AppConstants.defaultPadding),
          Text(
            message,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.outline,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _showAddTodoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const AddTodoDialog(),
    );
  }

  void _showEditTodoDialog(BuildContext context, Todo todo) {
    showDialog(
      context: context,
      builder: (context) => AddTodoDialog(todo: todo),
    );
  }

  void _showDeleteTodoDialog(BuildContext context, Todo todo) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deleteTodo),
        content: Text('Are you sure you want to delete "${todo.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () {
              context.read<TodoProvider>().deleteTodo(todo.id);
              Navigator.of(context).pop();
            },
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: Text(AppStrings.deleteTodo),
          ),
        ],
      ),
    );
  }

  void _showDeleteCompletedDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deleteCompleted),
        content: Text(AppStrings.deleteConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () {
              context.read<TodoProvider>().deleteCompletedTodos();
              Navigator.of(context).pop();
            },
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: Text(AppStrings.deleteCompleted),
          ),
        ],
      ),
    );
  }

  IconData _getThemeIcon(ThemeModeOption themeMode) {
    switch (themeMode) {
      case ThemeModeOption.light:
        return Icons.light_mode;
      case ThemeModeOption.dark:
        return Icons.dark_mode;
      case ThemeModeOption.system:
        return Icons.brightness_auto;
    }
  }

  void _showThemeSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const ThemeSettingsDialog(),
    );
  }

  void _showSearchFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => SearchFilterDialog(
        onFiltered: (filteredTodos) {
          setState(() {
            _filteredTodos = filteredTodos;
            _isSearchActive = true;
          });
        },
      ),
    );
  }

  void _clearSearch() {
    setState(() {
      _filteredTodos = null;
      _isSearchActive = false;
    });
  }

  void _handleToolsMenuSelection(String value) {
    switch (value) {
      case 'backup':
        _showBackupDialog(context);
        break;
      case 'templates':
        _showTemplatesBottomSheet(context);
        break;
      case 'voice':
        _showVoiceInputBottomSheet(context);
        break;
      case 'calendar':
        _navigateToCalendarSettings(context);
        break;
      case 'suggestions':
        _showSmartSuggestionsBottomSheet(context);
        break;
      case 'time_tracking':
        _showTimeTrackingBottomSheet(context);
        break;
      case 'analytics':
        _showAnalyticsBottomSheet(context);
        break;
    }
  }

  void _navigateToCalendarSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CalendarSettingsScreen(),
      ),
    );
  }

  void _showBackupDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const BackupRestoreDialog(),
    );
  }

  void _showTemplatesBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: const TemplatesWidget(),
        ),
      ),
    );
  }

  void _showVoiceInputBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.8,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: const VoiceInputWidget(),
        ),
      ),
    );
  }

  void _showSmartSuggestionsBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: const SmartSuggestionsWidget(),
        ),
      ),
    );
  }

  void _showTimeTrackingBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.5,
        minChildSize: 0.4,
        maxChildSize: 0.7,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: TimeTrackingWidget(selectedTodo: _selectedTodo),
        ),
      ),
    );
  }

  void _showCalendarIntegrationBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        minChildSize: 0.6,
        maxChildSize: 0.95,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: const CalendarIntegrationWidget(),
        ),
      ),
    );
  }

  void _showAnalyticsBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        minChildSize: 0.6,
        maxChildSize: 0.95,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: const AnalyticsWidget(),
        ),
      ),
    );
  }
}

// Action classes for keyboard shortcuts
class AddTodoAction extends Action<AddTodoIntent> {
  final VoidCallback callback;
  AddTodoAction(this.callback);

  @override
  Object? invoke(AddTodoIntent intent) {
    callback();
    return null;
  }
}

class OpenThemeSettingsAction extends Action<OpenThemeSettingsIntent> {
  final VoidCallback callback;
  OpenThemeSettingsAction(this.callback);

  @override
  Object? invoke(OpenThemeSettingsIntent intent) {
    callback();
    return null;
  }
}

class DeleteCompletedAction extends Action<DeleteCompletedIntent> {
  final VoidCallback callback;
  DeleteCompletedAction(this.callback);

  @override
  Object? invoke(DeleteCompletedIntent intent) {
    callback();
    return null;
  }
}

class CheckRemindersAction extends Action<CheckRemindersIntent> {
  final VoidCallback callback;
  CheckRemindersAction(this.callback);

  @override
  Object? invoke(CheckRemindersIntent intent) {
    callback();
    return null;
  }
}

class EditTodoAction extends Action<EditTodoIntent> {
  final VoidCallback callback;
  EditTodoAction(this.callback);

  @override
  Object? invoke(EditTodoIntent intent) {
    callback();
    return null;
  }
}

class ToggleTodoAction extends Action<ToggleTodoIntent> {
  final VoidCallback callback;
  ToggleTodoAction(this.callback);

  @override
  Object? invoke(ToggleTodoIntent intent) {
    callback();
    return null;
  }
}

class DeleteTodoAction extends Action<DeleteTodoIntent> {
  final VoidCallback callback;
  DeleteTodoAction(this.callback);

  @override
  Object? invoke(DeleteTodoIntent intent) {
    callback();
    return null;
  }
}

enum TodoFilter { all, pending, completed }
