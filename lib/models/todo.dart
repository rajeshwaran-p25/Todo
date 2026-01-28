import 'package:uuid/uuid.dart';

enum TodoPriority { low, medium, high }
enum RecurrenceType { none, daily, weekly, monthly }
enum WeekDay { monday, tuesday, wednesday, thursday, friday, saturday, sunday }

class Todo {
  final String id;
  final String title;
  final String? description;
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime? dueDate;
  final bool reminderEnabled;
  final int reminderIntervalMinutes; // Configurable interval in minutes
  final DateTime? lastReminderAt;
  final TodoPriority priority;
  final List<String> categories; // Tags/categories
  final List<String> tags; // Additional tags

  // Recurring todo fields
  final RecurrenceType recurrenceType;
  final int recurrenceInterval; // Every N days/weeks/months
  final DateTime? recurrenceEndDate;
  final List<WeekDay>? recurrenceWeekDays; // For weekly recurrence
  final int? recurrenceDayOfMonth; // For monthly recurrence (1-31)

  // Template fields
  final bool isTemplate;
  final String? templateName;
  final String? parentId; // For recurring instances

  // Sub-tasks and hierarchy
  final String? parentTodoId; // Parent todo ID for hierarchy
  final List<String> subTaskIds; // IDs of sub-tasks
  final int hierarchyLevel; // 0 = root, 1 = child, 2 = grandchild, etc.

  // Time tracking
  final Duration? estimatedDuration; // Estimated time to complete
  final Duration actualDuration; // Time actually spent
  final DateTime? startedAt; // When work started
  final DateTime? completedAt; // When actually completed

  Todo({
    String? id,
    required this.title,
    this.description,
    this.isCompleted = false,
    DateTime? createdAt,
    this.dueDate,
    this.reminderEnabled = false,
    this.reminderIntervalMinutes = 30, // Default 30 minutes
    this.lastReminderAt,
    this.priority = TodoPriority.medium,
    this.categories = const [],
    this.tags = const [],
    this.recurrenceType = RecurrenceType.none,
    this.recurrenceInterval = 1,
    this.recurrenceEndDate,
    this.recurrenceWeekDays,
    this.recurrenceDayOfMonth,
    this.isTemplate = false,
    this.templateName,
    this.parentId,
    this.parentTodoId,
    this.subTaskIds = const [],
    this.hierarchyLevel = 0,
    this.estimatedDuration,
    this.actualDuration = Duration.zero,
    this.startedAt,
    this.completedAt,
  }) :
    id = id ?? const Uuid().v4(),
    createdAt = createdAt ?? DateTime.now();

  // Copy with method for immutability
  Todo copyWith({
    String? id,
    String? title,
    String? description,
    bool? isCompleted,
    DateTime? createdAt,
    DateTime? dueDate,
    bool? reminderEnabled,
    int? reminderIntervalMinutes,
    DateTime? lastReminderAt,
    TodoPriority? priority,
    List<String>? categories,
    List<String>? tags,
    RecurrenceType? recurrenceType,
    int? recurrenceInterval,
    DateTime? recurrenceEndDate,
    List<WeekDay>? recurrenceWeekDays,
    int? recurrenceDayOfMonth,
    bool? isTemplate,
    String? templateName,
    String? parentId,
    String? parentTodoId,
    List<String>? subTaskIds,
    int? hierarchyLevel,
    Duration? estimatedDuration,
    Duration? actualDuration,
    DateTime? startedAt,
    DateTime? completedAt,
  }) {
    return Todo(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      dueDate: dueDate ?? this.dueDate,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderIntervalMinutes: reminderIntervalMinutes ?? this.reminderIntervalMinutes,
      lastReminderAt: lastReminderAt ?? this.lastReminderAt,
      priority: priority ?? this.priority,
      categories: categories ?? this.categories,
      tags: tags ?? this.tags,
      recurrenceType: recurrenceType ?? this.recurrenceType,
      recurrenceInterval: recurrenceInterval ?? this.recurrenceInterval,
      recurrenceEndDate: recurrenceEndDate ?? this.recurrenceEndDate,
      recurrenceWeekDays: recurrenceWeekDays ?? this.recurrenceWeekDays,
      recurrenceDayOfMonth: recurrenceDayOfMonth ?? this.recurrenceDayOfMonth,
      isTemplate: isTemplate ?? this.isTemplate,
      templateName: templateName ?? this.templateName,
      parentId: parentId ?? this.parentId,
      parentTodoId: parentTodoId ?? this.parentTodoId,
      subTaskIds: subTaskIds ?? this.subTaskIds,
      hierarchyLevel: hierarchyLevel ?? this.hierarchyLevel,
      estimatedDuration: estimatedDuration ?? this.estimatedDuration,
      actualDuration: actualDuration ?? this.actualDuration,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  // Convert to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'isCompleted': isCompleted ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'dueDate': dueDate?.toIso8601String(),
      'reminderEnabled': reminderEnabled ? 1 : 0,
      'reminderIntervalMinutes': reminderIntervalMinutes,
      'lastReminderAt': lastReminderAt?.toIso8601String(),
      'priority': priority.index, // Store enum as int
      'categories': categories.join(','), // Store as comma-separated string
      'tags': tags.join(','), // Store as comma-separated string
      'recurrenceType': recurrenceType.index,
      'recurrenceInterval': recurrenceInterval,
      'recurrenceEndDate': recurrenceEndDate?.toIso8601String(),
      'recurrenceWeekDays': recurrenceWeekDays?.map((d) => d.index).join(','),
      'recurrenceDayOfMonth': recurrenceDayOfMonth,
      'isTemplate': isTemplate ? 1 : 0,
      'templateName': templateName,
      'parentId': parentId,
      'parentTodoId': parentTodoId,
      'subTaskIds': subTaskIds.join(','),
      'hierarchyLevel': hierarchyLevel,
      'estimatedDuration': estimatedDuration?.inMinutes,
      'actualDuration': actualDuration.inMinutes,
      'startedAt': startedAt?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  // Create from Map (database retrieval)
  factory Todo.fromMap(Map<String, dynamic> map) {
    return Todo(
      id: map['id'],
      title: map['title'],
      description: map['description'],
      isCompleted: map['isCompleted'] == 1,
      createdAt: DateTime.parse(map['createdAt']),
      dueDate: map['dueDate'] != null ? DateTime.parse(map['dueDate']) : null,
      reminderEnabled: map['reminderEnabled'] == 1,
      reminderIntervalMinutes: map['reminderIntervalMinutes'] ?? 30,
      lastReminderAt: map['lastReminderAt'] != null ? DateTime.parse(map['lastReminderAt']) : null,
      priority: TodoPriority.values[map['priority'] ?? TodoPriority.medium.index],
      categories: (map['categories'] as String?)?.split(',').where((s) => s.isNotEmpty).toList() ?? [],
      tags: (map['tags'] as String?)?.split(',').where((s) => s.isNotEmpty).toList() ?? [],
      recurrenceType: RecurrenceType.values[map['recurrenceType'] ?? 0],
      recurrenceInterval: map['recurrenceInterval'] ?? 1,
      recurrenceEndDate: map['recurrenceEndDate'] != null ? DateTime.parse(map['recurrenceEndDate']) : null,
      recurrenceWeekDays: (map['recurrenceWeekDays'] as String?)?.split(',').map((s) => WeekDay.values[int.parse(s)]).toList(),
      recurrenceDayOfMonth: map['recurrenceDayOfMonth'],
      isTemplate: map['isTemplate'] == 1,
      templateName: map['templateName'],
      parentId: map['parentId'],
      parentTodoId: map['parentTodoId'],
      subTaskIds: (map['subTaskIds'] as String?)?.split(',').where((s) => s.isNotEmpty).toList() ?? [],
      hierarchyLevel: map['hierarchyLevel'] ?? 0,
      estimatedDuration: map['estimatedDuration'] != null ? Duration(minutes: map['estimatedDuration']) : null,
      actualDuration: Duration(minutes: map['actualDuration'] ?? 0),
      startedAt: map['startedAt'] != null ? DateTime.parse(map['startedAt']) : null,
      completedAt: map['completedAt'] != null ? DateTime.parse(map['completedAt']) : null,
    );
  }

  // Check if reminder should be shown
  bool shouldShowReminder() {
    if (!reminderEnabled || isCompleted) return false;

    if (lastReminderAt == null) return true;

    final now = DateTime.now();
    final timeSinceLastReminder = now.difference(lastReminderAt!);
    return timeSinceLastReminder.inMinutes >= reminderIntervalMinutes;
  }

  // Check if this todo should generate recurring instances
  bool get isRecurring => recurrenceType != RecurrenceType.none;

  // Sub-task methods
  bool get hasSubTasks => subTaskIds.isNotEmpty;
  bool get isSubTask => parentTodoId != null;

  // Time tracking methods
  bool get isInProgress => startedAt != null && completedAt == null && !isCompleted;
  Duration get currentSessionDuration => startedAt != null && completedAt == null
      ? DateTime.now().difference(startedAt!)
      : Duration.zero;

  void startWork() {
    if (startedAt == null) {
      // This would need to be done through a copyWith call in the provider
    }
  }

  void stopWork() {
    if (startedAt != null && completedAt == null) {
      final sessionDuration = DateTime.now().difference(startedAt!);
      // This would need to be done through a copyWith call in the provider
    }
  }

  // Progress calculation for todos with subtasks
  double get progress {
    if (!hasSubTasks) return isCompleted ? 1.0 : 0.0;

    // This would need to be calculated based on subtask completion
    // For now, return simple completion status
    return isCompleted ? 1.0 : 0.0;
  }

  // Get the next occurrence date for recurring todos
  DateTime? getNextOccurrence({DateTime? fromDate}) {
    if (!isRecurring) return null;

    final baseDate = fromDate ?? (dueDate ?? createdAt);
    final now = DateTime.now();

    switch (recurrenceType) {
      case RecurrenceType.daily:
        var nextDate = baseDate;
        while (nextDate.isBefore(now) || nextDate.isAtSameMomentAs(baseDate)) {
          nextDate = nextDate.add(Duration(days: recurrenceInterval));
        }
        return nextDate;

      case RecurrenceType.weekly:
        if (recurrenceWeekDays != null && recurrenceWeekDays!.isNotEmpty) {
          // Specific weekdays
          var checkDate = baseDate;
          while (checkDate.isBefore(now) || checkDate.isAtSameMomentAs(baseDate)) {
            checkDate = checkDate.add(const Duration(days: 1));
          }

          // Find next occurrence on specified weekdays
          for (int i = 0; i < 7; i++) {
            final checkDay = WeekDay.values[checkDate.weekday - 1];
            if (recurrenceWeekDays!.contains(checkDay)) {
              return checkDate;
            }
            checkDate = checkDate.add(const Duration(days: 1));
          }
        } else {
          // Every N weeks
          var nextDate = baseDate;
          while (nextDate.isBefore(now) || nextDate.isAtSameMomentAs(baseDate)) {
            nextDate = nextDate.add(Duration(days: 7 * recurrenceInterval));
          }
          return nextDate;
        }
        break;

      case RecurrenceType.monthly:
        if (recurrenceDayOfMonth != null) {
          // Specific day of month
          var nextDate = DateTime(baseDate.year, baseDate.month, recurrenceDayOfMonth!);
          if (nextDate.isBefore(now) || nextDate.isAtSameMomentAs(baseDate)) {
            nextDate = DateTime(baseDate.year, baseDate.month + recurrenceInterval, recurrenceDayOfMonth!);
          }
          return nextDate;
        } else {
          // Every N months
          var nextDate = baseDate;
          while (nextDate.isBefore(now) || nextDate.isAtSameMomentAs(baseDate)) {
            nextDate = DateTime(
              baseDate.year,
              baseDate.month + recurrenceInterval,
              baseDate.day,
            );
          }
          return nextDate;
        }

      default:
        return null;
    }
    return null;
  }

  // Check if recurrence should continue
  bool shouldContinueRecurrence() {
    if (!isRecurring) return false;
    if (recurrenceEndDate == null) return true;
    return recurrenceEndDate!.isAfter(DateTime.now());
  }

  // Create a new instance for recurring todo
  Todo createRecurringInstance(DateTime newDueDate) {
    return copyWith(
      id: null, // Generate new ID
      isCompleted: false,
      dueDate: newDueDate,
      lastReminderAt: null,
      parentId: id,
      createdAt: DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'Todo(id: $id, title: $title, isCompleted: $isCompleted, priority: $priority, recurrence: $recurrenceType, isTemplate: $isTemplate)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Todo && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
