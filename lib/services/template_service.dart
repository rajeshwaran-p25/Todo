import '../models/todo.dart';
import '../database/database_helper.dart';

class TemplateService {
  static final TemplateService _instance = TemplateService._internal();
  factory TemplateService() => _instance;
  TemplateService._internal();

  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Create a template from an existing todo
  Future<String?> createTemplateFromTodo(Todo todo, String templateName) async {
    try {
      final template = todo.copyWith(
        id: null, // Generate new ID
        isTemplate: true,
        templateName: templateName,
        isCompleted: false,
        createdAt: DateTime.now(),
        lastReminderAt: null,
      );

      final id = await _databaseHelper.insertTodo(template);
      return id > 0 ? template.id : null;
    } catch (e) {
      print('Error creating template: $e');
      return null;
    }
  }

  // Create a new template from scratch
  Future<String?> createTemplate({
    required String name,
    required String title,
    String? description,
    TodoPriority priority = TodoPriority.medium,
    List<String> categories = const [],
    List<String> tags = const [],
    bool reminderEnabled = false,
    int reminderIntervalMinutes = 30,
    RecurrenceType recurrenceType = RecurrenceType.none,
    int recurrenceInterval = 1,
  }) async {
    try {
      final template = Todo(
        title: title,
        description: description,
        priority: priority,
        categories: categories,
        tags: tags,
        reminderEnabled: reminderEnabled,
        reminderIntervalMinutes: reminderIntervalMinutes,
        recurrenceType: recurrenceType,
        recurrenceInterval: recurrenceInterval,
        isTemplate: true,
        templateName: name,
      );

      final id = await _databaseHelper.insertTodo(template);
      return id > 0 ? template.id : null;
    } catch (e) {
      print('Error creating template: $e');
      return null;
    }
  }

  // Get all templates
  Future<List<Todo>> getAllTemplates() async {
    try {
      return await _databaseHelper.getAllTemplates();
    } catch (e) {
      print('Error getting templates: $e');
      return [];
    }
  }

  // Create todo from template
  Future<String?> createTodoFromTemplate(String templateId, {
    DateTime? dueDate,
    String? customTitle,
    String? customDescription,
  }) async {
    try {
      final templates = await _databaseHelper.getAllTemplates();
      final template = templates.firstWhere((t) => t.id == templateId);

      final todo = template.copyWith(
        id: null, // Generate new ID
        title: customTitle ?? template.title,
        description: customDescription ?? template.description,
        dueDate: dueDate,
        isTemplate: false,
        templateName: null,
        isCompleted: false,
        createdAt: DateTime.now(),
        lastReminderAt: null,
      );

      final id = await _databaseHelper.insertTodo(todo);
      return id > 0 ? todo.id : null;
    } catch (e) {
      print('Error creating todo from template: $e');
      return null;
    }
  }

  // Update template
  Future<bool> updateTemplate(Todo template) async {
    try {
      if (!template.isTemplate) return false;
      await _databaseHelper.updateTodo(template);
      return true;
    } catch (e) {
      print('Error updating template: $e');
      return false;
    }
  }

  // Delete template
  Future<bool> deleteTemplate(String templateId) async {
    try {
      await _databaseHelper.deleteTodo(templateId);
      return true;
    } catch (e) {
      print('Error deleting template: $e');
      return false;
    }
  }

  // Get template by ID
  Future<Todo?> getTemplate(String templateId) async {
    try {
      final templates = await _databaseHelper.getAllTemplates();
      return templates.firstWhere((t) => t.id == templateId);
    } catch (e) {
      print('Error getting template: $e');
      return null;
    }
  }

  // Get predefined templates (built-in templates)
  List<Map<String, dynamic>> getPredefinedTemplates() {
    return [
      {
        'name': 'Work Meeting',
        'title': 'Meeting: ',
        'description': 'Meeting agenda and notes',
        'priority': TodoPriority.high,
        'categories': ['Work'],
        'tags': ['meeting'],
        'reminderEnabled': true,
        'reminderIntervalMinutes': 15,
      },
      {
        'name': 'Personal Task',
        'title': 'Personal: ',
        'description': 'Personal task description',
        'priority': TodoPriority.medium,
        'categories': ['Personal'],
        'tags': ['personal'],
        'reminderEnabled': false,
      },
      {
        'name': 'Shopping Item',
        'title': 'Buy: ',
        'description': 'Shopping list item',
        'priority': TodoPriority.low,
        'categories': ['Shopping'],
        'tags': ['shopping'],
        'reminderEnabled': false,
      },
      {
        'name': 'Daily Review',
        'title': 'Daily Review',
        'description': 'Review daily accomplishments and plan for tomorrow',
        'priority': TodoPriority.medium,
        'categories': ['Personal'],
        'tags': ['review', 'daily'],
        'reminderEnabled': true,
        'reminderIntervalMinutes': 60,
        'recurrenceType': RecurrenceType.daily,
        'recurrenceInterval': 1,
      },
      {
        'name': 'Weekly Planning',
        'title': 'Weekly Planning',
        'description': 'Plan tasks and goals for the upcoming week',
        'priority': TodoPriority.high,
        'categories': ['Work', 'Personal'],
        'tags': ['planning', 'weekly'],
        'reminderEnabled': true,
        'reminderIntervalMinutes': 240, // 4 hours
        'recurrenceType': RecurrenceType.weekly,
        'recurrenceInterval': 1,
      },
    ];
  }

  // Create predefined templates (run once during app setup)
  Future<void> createPredefinedTemplates() async {
    try {
      final existingTemplates = await getAllTemplates();
      final predefinedTemplates = getPredefinedTemplates();

      for (final templateData in predefinedTemplates) {
        // Check if template already exists
        final exists = existingTemplates.any((t) => t.templateName == templateData['name']);
        if (!exists) {
          await createTemplate(
            name: templateData['name'],
            title: templateData['title'],
            description: templateData['description'],
            priority: templateData['priority'],
            categories: List<String>.from(templateData['categories']),
            tags: List<String>.from(templateData['tags']),
            reminderEnabled: templateData['reminderEnabled'] ?? false,
            reminderIntervalMinutes: templateData['reminderIntervalMinutes'] ?? 30,
            recurrenceType: templateData['recurrenceType'] ?? RecurrenceType.none,
            recurrenceInterval: templateData['recurrenceInterval'] ?? 1,
          );
        }
      }
    } catch (e) {
      print('Error creating predefined templates: $e');
    }
  }
}
