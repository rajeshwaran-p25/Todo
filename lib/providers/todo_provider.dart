import 'package:flutter/foundation.dart';
import '../models/todo.dart';
import '../database/database_helper.dart';
import '../services/notification_service.dart';
import '../services/reminder_scheduler.dart';
import '../services/template_service.dart';
import '../services/recurring_service.dart';
import '../services/backup_service.dart';
import '../services/time_tracking_service.dart';
import '../services/analytics_service.dart';
import '../services/voice_input_service.dart';
import '../services/calendar_service.dart';
import '../services/smart_suggestions_service.dart';

class TodoProvider with ChangeNotifier {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final NotificationService _notificationService = NotificationService();
  final ReminderScheduler _reminderScheduler = ReminderScheduler();
  final TemplateService _templateService = TemplateService();
  final RecurringService _recurringService = RecurringService();
  final BackupService _backupService = BackupService();
  final TimeTrackingService _timeTrackingService = TimeTrackingService();
  final AnalyticsService _analyticsService = AnalyticsService();
  final VoiceInputService _voiceInputService = VoiceInputService();
  final CalendarService _calendarService = CalendarService();
  final SmartSuggestionsService _smartSuggestionsService = SmartSuggestionsService();

  List<Todo> _todos = [];
  bool _isLoading = false;

  List<Todo> get todos => _todos;
  bool get isLoading => _isLoading;
  List<Todo> get pendingTodos => _todos.where((todo) => !todo.isCompleted).toList();
  List<Todo> get completedTodos => _todos.where((todo) => todo.isCompleted).toList();
  bool get isVoiceAvailable => _voiceInputService.speechEnabled;

  // Constructor that initializes the provider
  TodoProvider() {
    initialize();
  }

  // Initialize the provider
  Future<void> initialize() async {
    await _notificationService.initialize();
    await _notificationService.requestPermissions();
    _reminderScheduler.startScheduler();
    await loadTodos();

    // Create predefined templates if this is first run
    await createPredefinedTemplates();

    // Process recurring todos
    await processRecurringTodos();
  }

  // Load all todos from database
  Future<void> loadTodos() async {
    _isLoading = true;
    notifyListeners();

    try {
      _todos = await _databaseHelper.getAllTodos();
    } catch (e) {
      print('Error loading todos: $e');
      _todos = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Add a new todo
  Future<bool> addTodo(Todo todo) async {
    try {
      await _databaseHelper.insertTodo(todo);
      await loadTodos(); // Reload to get updated list
      return true;
    } catch (e) {
      print('Error adding todo: $e');
      return false;
    }
  }

  // Update an existing todo
  Future<bool> updateTodo(Todo todo) async {
    try {
      await _databaseHelper.updateTodo(todo);
      await loadTodos(); // Reload to get updated list

      // Cancel notification if todo is completed or reminder disabled
      if (todo.isCompleted || !todo.reminderEnabled) {
        await _notificationService.cancelTodoReminder(todo.id);
      }

      return true;
    } catch (e) {
      print('Error updating todo: $e');
      return false;
    }
  }

  // Delete a todo
  Future<bool> deleteTodo(String id) async {
    try {
      await _notificationService.cancelTodoReminder(id);
      await _databaseHelper.deleteTodo(id);
      await loadTodos(); // Reload to get updated list
      return true;
    } catch (e) {
      print('Error deleting todo: $e');
      return false;
    }
  }

  // Toggle completion status
  Future<bool> toggleTodoCompletion(String id) async {
    try {
      final todo = _todos.firstWhere((t) => t.id == id);
      final updatedTodo = todo.copyWith(isCompleted: !todo.isCompleted);
      return await updateTodo(updatedTodo);
    } catch (e) {
      print('Error toggling todo completion: $e');
      return false;
    }
  }

  // Delete all completed todos
  Future<bool> deleteCompletedTodos() async {
    try {
      // Cancel notifications for completed todos
      for (final todo in completedTodos) {
        await _notificationService.cancelTodoReminder(todo.id);
      }

      await _databaseHelper.deleteCompletedTodos();
      await loadTodos();
      return true;
    } catch (e) {
      print('Error deleting completed todos: $e');
      return false;
    }
  }

  // Get todo statistics
  Future<Map<String, dynamic>> getTodoStats() async {
    try {
      return await _databaseHelper.getTodoStats();
    } catch (e) {
      print('Error getting todo stats: $e');
      return {
        'total': 0,
        'completed': 0,
        'pending': 0,
        'withReminders': 0,
        'highPriority': 0,
        'mediumPriority': 0,
        'lowPriority': 0,
      };
    }
  }

  // Search and filter todos
  List<Todo> searchAndFilterTodos({
    String? query,
    List<String>? categories,
    List<String>? tags,
    TodoPriority? priority,
    bool? isCompleted,
    bool? hasReminders,
    bool? hasDueDate,
  }) {
    List<Todo> filteredTodos = List.from(_todos);

    // Text search
    if (query != null && query.isNotEmpty) {
      final searchTerm = query.toLowerCase();
      filteredTodos = filteredTodos.where((todo) {
        return todo.title.toLowerCase().contains(searchTerm) ||
               (todo.description?.toLowerCase().contains(searchTerm) ?? false) ||
               todo.categories.any((cat) => cat.toLowerCase().contains(searchTerm)) ||
               todo.tags.any((tag) => tag.toLowerCase().contains(searchTerm));
      }).toList();
    }

    // Category filter
    if (categories != null && categories.isNotEmpty) {
      filteredTodos = filteredTodos.where((todo) {
        return categories.any((category) => todo.categories.contains(category));
      }).toList();
    }

    // Tag filter
    if (tags != null && tags.isNotEmpty) {
      filteredTodos = filteredTodos.where((todo) {
        return tags.any((tag) => todo.tags.contains(tag));
      }).toList();
    }

    // Priority filter
    if (priority != null) {
      filteredTodos = filteredTodos.where((todo) => todo.priority == priority).toList();
    }

    // Completion status filter
    if (isCompleted != null) {
      filteredTodos = filteredTodos.where((todo) => todo.isCompleted == isCompleted).toList();
    }

    // Reminder filter
    if (hasReminders != null) {
      filteredTodos = filteredTodos.where((todo) => todo.reminderEnabled == hasReminders).toList();
    }

    // Due date filter
    if (hasDueDate != null) {
      filteredTodos = filteredTodos.where((todo) => (todo.dueDate != null) == hasDueDate).toList();
    }

    return filteredTodos;
  }

  // Get all unique categories
  List<String> getAllCategories() {
    final categories = <String>{};
    for (final todo in _todos) {
      categories.addAll(todo.categories);
    }
    return categories.toList()..sort();
  }

  // Get all unique tags
  List<String> getAllTags() {
    final tags = <String>{};
    for (final todo in _todos) {
      tags.addAll(todo.tags);
    }
    return tags.toList()..sort();
  }

  // Get todos by category
  List<Todo> getTodosByCategory(String category) {
    return _todos.where((todo) => todo.categories.contains(category)).toList();
  }

  // Get todos by tag
  List<Todo> getTodosByTag(String tag) {
    return _todos.where((todo) => todo.tags.contains(tag)).toList();
  }

  // Get todos by priority
  List<Todo> getTodosByPriority(TodoPriority priority) {
    return _todos.where((todo) => todo.priority == priority).toList();
  }

  // Manual reminder check (for testing)
  Future<void> checkReminders() async {
    await _reminderScheduler.triggerReminderCheck();
  }

  // Get upcoming reminders
  Future<List<Todo>> getUpcomingReminders() async {
    return await _reminderScheduler.getUpcomingReminders();
  }

  // Create todo from parsed voice data
  Future<String?> addTodoFromParsedData(Map<String, dynamic> parsedData) async {
    try {
      final todo = Todo(
        title: parsedData['title'] ?? 'Voice Todo',
        description: parsedData['description'],
        priority: _parsePriority(parsedData['priority']),
        categories: List<String>.from(parsedData['categories'] ?? []),
        tags: [], // Voice input doesn't typically handle tags
        dueDate: parsedData['dueDate'],
        reminderEnabled: parsedData['reminderEnabled'] ?? false,
      );

      final id = await _databaseHelper.insertTodo(todo);
      if (id > 0) {
        await loadTodos();
        return todo.id;
      }
      return null;
    } catch (e) {
      print('Error creating todo from parsed data: $e');
      return null;
    }
  }

  TodoPriority _parsePriority(String? priority) {
    switch (priority?.toLowerCase()) {
      case 'high':
        return TodoPriority.high;
      case 'medium':
        return TodoPriority.medium;
      case 'low':
        return TodoPriority.low;
      default:
        return TodoPriority.medium;
    }
  }

  // Template methods
  Future<List<Todo>> getAllTemplates() async {
    try {
      return await _templateService.getAllTemplates();
    } catch (e) {
      print('Error getting templates: $e');
      return [];
    }
  }

  Future<String?> createTemplateFromTodo(Todo todo, String templateName) async {
    try {
      return await _templateService.createTemplateFromTodo(todo, templateName);
    } catch (e) {
      print('Error creating template: $e');
      return null;
    }
  }

  Future<String?> createTodoFromTemplate(String templateId, {
    DateTime? dueDate,
    String? customTitle,
    String? customDescription,
  }) async {
    try {
      final todoId = await _templateService.createTodoFromTemplate(
        templateId,
        dueDate: dueDate,
        customTitle: customTitle,
        customDescription: customDescription,
      );
      if (todoId != null) {
        await loadTodos(); // Refresh the list
      }
      return todoId;
    } catch (e) {
      print('Error creating todo from template: $e');
      return null;
    }
  }

  Future<void> createPredefinedTemplates() async {
    try {
      await _templateService.createPredefinedTemplates();
    } catch (e) {
      print('Error creating predefined templates: $e');
    }
  }

  // Recurring todo methods
  Future<String?> createRecurringTodo({
    required String title,
    String? description,
    required DateTime startDate,
    required RecurrenceType recurrenceType,
    int recurrenceInterval = 1,
    DateTime? recurrenceEndDate,
    List<WeekDay>? recurrenceWeekDays,
    int? recurrenceDayOfMonth,
    TodoPriority priority = TodoPriority.medium,
    List<String> categories = const [],
    List<String> tags = const [],
    bool reminderEnabled = false,
    int reminderIntervalMinutes = 30,
  }) async {
    try {
      final todoId = await _recurringService.createRecurringTodo(
        title: title,
        description: description,
        startDate: startDate,
        recurrenceType: recurrenceType,
        recurrenceInterval: recurrenceInterval,
        recurrenceEndDate: recurrenceEndDate,
        recurrenceWeekDays: recurrenceWeekDays,
        recurrenceDayOfMonth: recurrenceDayOfMonth,
        priority: priority,
        categories: categories,
        tags: tags,
        reminderEnabled: reminderEnabled,
        reminderIntervalMinutes: reminderIntervalMinutes,
      );
      if (todoId != null) {
        await loadTodos(); // Refresh the list
      }
      return todoId;
    } catch (e) {
      print('Error creating recurring todo: $e');
      return null;
    }
  }

  Future<void> processRecurringTodos() async {
    try {
      final instancesCreated = await _recurringService.processRecurringTodos();
      if (instancesCreated > 0) {
        await loadTodos(); // Refresh the list if new instances were created
      }
    } catch (e) {
      print('Error processing recurring todos: $e');
    }
  }

  // Backup methods
  Future<String> exportToJson() async {
    try {
      return await _backupService.exportToJson();
    } catch (e) {
      throw Exception('Failed to export data: $e');
    }
  }

  Future<String> exportToCsv() async {
    try {
      return await _backupService.exportToCsv();
    } catch (e) {
      throw Exception('Failed to export to CSV: $e');
    }
  }

  Future<String> saveBackup({String format = 'json'}) async {
    try {
      return await _backupService.saveBackup(format: format);
    } catch (e) {
      throw Exception('Failed to save backup: $e');
    }
  }

  Future<int> importFromJson(String jsonContent) async {
    try {
      final importedCount = await _backupService.importFromJson(jsonContent);
      if (importedCount > 0) {
        await loadTodos(); // Refresh the list
      }
      return importedCount;
    } catch (e) {
      throw Exception('Failed to import JSON: $e');
    }
  }

  Future<int> importFromCsv(String csvContent) async {
    try {
      final importedCount = await _backupService.importFromCsv(csvContent);
      if (importedCount > 0) {
        await loadTodos(); // Refresh the list
      }
      return importedCount;
    } catch (e) {
      throw Exception('Failed to import CSV: $e');
    }
  }

  Future<int> loadBackup(String filePath) async {
    try {
      final importedCount = await _backupService.loadBackup(filePath);
      if (importedCount > 0) {
        await loadTodos(); // Refresh the list
      }
      return importedCount;
    } catch (e) {
      throw Exception('Failed to load backup: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getBackupFiles() async {
    try {
      return await _backupService.getBackupFiles();
    } catch (e) {
      print('Error getting backup files: $e');
      return [];
    }
  }

  Future<void> deleteBackup(String filePath) async {
    try {
      await _backupService.deleteBackup(filePath);
    } catch (e) {
      print('Error deleting backup: $e');
    }
  }

  // Time tracking methods
  Future<bool> startWork(String todoId) async {
    try {
      final success = await _timeTrackingService.startWork(todoId);
      if (success) {
        await loadTodos(); // Refresh to show updated status
      }
      return success;
    } catch (e) {
      print('Error starting work: $e');
      return false;
    }
  }

  Future<bool> stopWork(String todoId) async {
    try {
      final success = await _timeTrackingService.stopWork(todoId);
      if (success) {
        await loadTodos(); // Refresh to show updated time
      }
      return success;
    } catch (e) {
      print('Error stopping work: $e');
      return false;
    }
  }

  Future<Map<String, DateTime>> getActiveWorkSessions() async {
    try {
      return _timeTrackingService.getAllActiveSessions();
    } catch (e) {
      print('Error getting active sessions: $e');
      return {};
    }
  }

  Duration getCurrentSessionDuration(String todoId) {
    return _timeTrackingService.getCurrentSessionDuration(todoId);
  }

  Future<bool> completeTodoWithTracking(String todoId) async {
    try {
      await stopWork(todoId);
      final success = await _timeTrackingService.completeTodo(todoId);
      if (success) {
        await loadTodos(); // Refresh to show completed status
      }
      return success;
    } catch (e) {
      print('Error completing todo with tracking: $e');
      return false;
    }
  }

  // Analytics methods
  Future<Map<String, dynamic>> getComprehensiveAnalytics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      return await _analyticsService.getComprehensiveAnalytics(
        startDate: startDate,
        endDate: endDate,
      );
    } catch (e) {
      print('Error getting analytics: $e');
      return {};
    }
  }

  Future<Map<String, dynamic>> getProductivityMetrics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final todos = await _databaseHelper.getFilteredTodos(
        startDate: startDate,
        endDate: endDate,
      );
      return await _timeTrackingService.getProductivityMetrics(
        startDate: startDate,
        endDate: endDate,
      );
    } catch (e) {
      print('Error getting productivity metrics: $e');
      return {};
    }
  }

  // Voice input methods
  Future<bool> initializeVoiceInput() async {
    try {
      return await _voiceInputService.initialize();
    } catch (e) {
      print('Error initializing voice input: $e');
      return false;
    }
  }

  Future<bool> startVoiceListening({
    Function(String)? onResult,
    Function(String)? onPartialResult,
    Function()? onStarted,
    Function()? onStopped,
    Function(String)? onError,
  }) async {
    _voiceInputService.onResult = onResult;
    _voiceInputService.onPartialResult = onPartialResult;
    _voiceInputService.onListeningStarted = onStarted;
    _voiceInputService.onListeningStopped = onStopped;
    _voiceInputService.onError = onError;

    try {
      return await _voiceInputService.startListening();
    } catch (e) {
      print('Error starting voice listening: $e');
      return false;
    }
  }

  Future<void> stopVoiceListening() async {
    try {
      await _voiceInputService.stopListening();
    } catch (e) {
      print('Error stopping voice listening: $e');
    }
  }

  Map<String, dynamic> parseVoiceCommand(String command) {
    return _voiceInputService.parseTodoCommand(command);
  }

  bool get isVoiceListening => _voiceInputService.isListening;

  // Calendar integration methods
  Future<List<Map<String, dynamic>>> getCalendarEvents({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      return await _calendarService.getCalendarEvents(
        startDate: startDate,
        endDate: endDate,
      );
    } catch (e) {
      print('Error getting calendar events: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> findCalendarConflicts(List<Todo> todos) async {
    try {
      return await _calendarService.findCalendarConflicts(todos);
    } catch (e) {
      print('Error finding calendar conflicts: $e');
      return [];
    }
  }

  Future<List<DateTime>> suggestOptimalTimes({
    required DateTime startDate,
    required DateTime endDate,
    int durationMinutes = 60,
  }) async {
    try {
      return await _calendarService.suggestOptimalTimes(
        startDate: startDate,
        endDate: endDate,
        durationMinutes: durationMinutes,
      );
    } catch (e) {
      print('Error suggesting optimal times: $e');
      return [];
    }
  }

  Future<bool> addTodoToCalendar(Todo todo) async {
    try {
      return await _calendarService.addTodoToCalendar(todo);
    } catch (e) {
      print('Error adding todo to calendar: $e');
      return false;
    }
  }

  // Smart suggestions methods
  Future<List<Map<String, dynamic>>> getSmartSuggestions({int limit = 5}) async {
    try {
      return await _smartSuggestionsService.getSmartSuggestions(limit: limit);
    } catch (e) {
      print('Error getting smart suggestions: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getContextAwareSuggestions() async {
    try {
      return await _smartSuggestionsService.getContextAwareSuggestions();
    } catch (e) {
      print('Error getting context-aware suggestions: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getPersonalizedRecommendations() async {
    try {
      return await _smartSuggestionsService.getPersonalizedRecommendations();
    } catch (e) {
      print('Error getting personalized recommendations: $e');
      return [];
    }
  }

  // Sub-task methods
  Future<List<Todo>> getSubTasks(String parentTodoId) async {
    try {
      return await _databaseHelper.getSubTasks(parentTodoId);
    } catch (e) {
      print('Error getting sub-tasks: $e');
      return [];
    }
  }

  Future<List<Todo>> getTodoHierarchy(String rootTodoId) async {
    try {
      return await _databaseHelper.getTodoHierarchy(rootTodoId);
    } catch (e) {
      print('Error getting todo hierarchy: $e');
      return [];
    }
  }

  Future<String?> addSubTask(String parentTodoId, {
    required String title,
    String? description,
    TodoPriority priority = TodoPriority.medium,
    List<String> categories = const [],
    List<String> tags = const [],
    DateTime? dueDate,
  }) async {
    try {
      // Get parent todo to determine hierarchy level
      final parentTodo = await _databaseHelper.getTodo(parentTodoId);
      if (parentTodo == null) return null;

      final subTask = Todo(
        title: title,
        description: description,
        priority: priority,
        categories: categories,
        tags: tags,
        dueDate: dueDate,
        parentTodoId: parentTodoId,
        hierarchyLevel: parentTodo.hierarchyLevel + 1,
      );

      final subTaskId = await _databaseHelper.insertTodo(subTask);

      // Update parent todo's subTaskIds
      final updatedParent = parentTodo.copyWith(
        subTaskIds: [...parentTodo.subTaskIds, subTask.id!],
      );
      await _databaseHelper.updateTodo(updatedParent);

      await loadTodos(); // Refresh the list
      return subTaskId > 0 ? subTask.id : null;
    } catch (e) {
      print('Error adding sub-task: $e');
      return null;
    }
  }

  // Enhanced todo creation with sub-tasks support
  Future<String?> createTodoWithSubTasks({
    required String title,
    String? description,
    List<String>? subTaskTitles,
    TodoPriority priority = TodoPriority.medium,
    List<String> categories = const [],
    List<String> tags = const [],
    DateTime? dueDate,
  }) async {
    try {
      // Create main todo
      final mainTodo = Todo(
        title: title,
        description: description,
        priority: priority,
        categories: categories,
        tags: tags,
        dueDate: dueDate,
        subTaskIds: [], // Will be populated with sub-task IDs
      );

      final mainTodoId = await _databaseHelper.insertTodo(mainTodo);
      if (mainTodoId <= 0) return null;

      // Create sub-tasks if provided
      final subTaskIds = <String>[];
      if (subTaskTitles != null && subTaskTitles.isNotEmpty) {
        for (final subTaskTitle in subTaskTitles) {
          final subTaskId = await addSubTask(
            mainTodo.id!,
            title: subTaskTitle,
            priority: priority,
            categories: categories,
            tags: tags,
          );
          if (subTaskId != null) {
            subTaskIds.add(subTaskId);
          }
        }

        // Update main todo with sub-task IDs
        final updatedMainTodo = mainTodo.copyWith(
          id: mainTodo.id,
          subTaskIds: subTaskIds,
        );
        await _databaseHelper.updateTodo(updatedMainTodo);
      }

      await loadTodos(); // Refresh the list
      return mainTodo.id;
    } catch (e) {
      print('Error creating todo with sub-tasks: $e');
      return null;
    }
  }

  Future<List<Todo>> getTodosWithDueDates() async {
    return await _databaseHelper.getTodosWithDueDates();
  }

  Future<List<Todo>> importCalendarEventsAsTodos({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return await _calendarService.importCalendarEventsAsTodos(
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<void> syncWithCalendar() async {
    // Sync todos with due dates to calendar
    final todosWithDueDates = await getTodosWithDueDates();
    for (final todo in todosWithDueDates) {
      await _calendarService.addTodoToCalendar(todo);
    }
  }

  Future<List<Todo>> getAllTodos() async {
    return await _databaseHelper.getAllTodos();
  }

  @override
  void dispose() {
    _reminderScheduler.stopScheduler();
    super.dispose();
  }
}
