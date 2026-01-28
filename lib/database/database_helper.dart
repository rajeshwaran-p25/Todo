import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/todo.dart';

class DatabaseHelper {
  static const _databaseName = 'todo_app.db';
  static const _databaseVersion = 4;

  static const tableTodos = 'todos';

  // Singleton pattern
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path = join(await getDatabasesPath(), _databaseName);
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableTodos (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        isCompleted INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL,
        dueDate TEXT,
        reminderEnabled INTEGER NOT NULL DEFAULT 0,
        reminderIntervalMinutes INTEGER NOT NULL DEFAULT 30,
        lastReminderAt TEXT,
        priority INTEGER NOT NULL DEFAULT 1,
        categories TEXT,
        tags TEXT,
        recurrenceType INTEGER NOT NULL DEFAULT 0,
        recurrenceInterval INTEGER NOT NULL DEFAULT 1,
        recurrenceEndDate TEXT,
        recurrenceWeekDays TEXT,
        recurrenceDayOfMonth INTEGER,
        isTemplate INTEGER NOT NULL DEFAULT 0,
        templateName TEXT,
        parentId TEXT,
        parentTodoId TEXT,
        subTaskIds TEXT,
        hierarchyLevel INTEGER NOT NULL DEFAULT 0,
        estimatedDuration INTEGER,
        actualDuration INTEGER NOT NULL DEFAULT 0,
        startedAt TEXT,
        completedAt TEXT
      )
    ''');

    // Create indexes for better performance
    await db.execute('CREATE INDEX idx_todos_completed ON $tableTodos(isCompleted)');
    await db.execute('CREATE INDEX idx_todos_created ON $tableTodos(createdAt)');
    await db.execute('CREATE INDEX idx_todos_reminder ON $tableTodos(reminderEnabled, lastReminderAt)');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle database upgrades here
    if (oldVersion < 2 && newVersion >= 2) {
      // Migrate from version 1 to 2: Add priority, categories, and tags columns
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN priority INTEGER NOT NULL DEFAULT 1');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN categories TEXT');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN tags TEXT');

      // Create index for priority for better query performance
      await db.execute('CREATE INDEX idx_todos_priority ON $tableTodos(priority)');
    }

    if (oldVersion < 3 && newVersion >= 3) {
      // Migrate from version 2 to 3: Add recurring and template columns
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN recurrenceType INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN recurrenceInterval INTEGER NOT NULL DEFAULT 1');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN recurrenceEndDate TEXT');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN recurrenceWeekDays TEXT');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN recurrenceDayOfMonth INTEGER');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN isTemplate INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN templateName TEXT');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN parentId TEXT');

      // Create indexes for better query performance
      await db.execute('CREATE INDEX idx_todos_recurrence ON $tableTodos(recurrenceType)');
      await db.execute('CREATE INDEX idx_todos_template ON $tableTodos(isTemplate)');
      await db.execute('CREATE INDEX idx_todos_parent ON $tableTodos(parentId)');
    }

    if (oldVersion < 4 && newVersion >= 4) {
      // Migrate from version 3 to 4: Add sub-tasks, hierarchy, and time tracking fields
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN parentTodoId TEXT');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN subTaskIds TEXT');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN hierarchyLevel INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN estimatedDuration INTEGER');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN actualDuration INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN startedAt TEXT');
      await db.execute('ALTER TABLE $tableTodos ADD COLUMN completedAt TEXT');

      // Create indexes for better query performance
      await db.execute('CREATE INDEX idx_todos_parent_todo ON $tableTodos(parentTodoId)');
      await db.execute('CREATE INDEX idx_todos_hierarchy ON $tableTodos(hierarchyLevel)');
    }
  }

  // CRUD Operations

  // Create
  Future<int> insertTodo(Todo todo) async {
    final db = await database;
    return await db.insert(
      tableTodos,
      todo.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Read all todos
  Future<List<Todo>> getAllTodos() async {
    final db = await database;
    final maps = await db.query(
      tableTodos,
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Read todos by completion status
  Future<List<Todo>> getTodosByStatus(bool isCompleted) async {
    final db = await database;
    final maps = await db.query(
      tableTodos,
      where: 'isCompleted = ?',
      whereArgs: [isCompleted ? 1 : 0],
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Read todos that need reminders
  Future<List<Todo>> getTodosNeedingReminders() async {
    final db = await database;
    final maps = await db.query(
      tableTodos,
      where: 'reminderEnabled = 1 AND isCompleted = 0',
      orderBy: 'lastReminderAt ASC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Read single todo
  Future<Todo?> getTodo(String id) async {
    final db = await database;
    final maps = await db.query(
      tableTodos,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return Todo.fromMap(maps.first);
    }
    return null;
  }

  // Update
  Future<int> updateTodo(Todo todo) async {
    final db = await database;
    return await db.update(
      tableTodos,
      todo.toMap(),
      where: 'id = ?',
      whereArgs: [todo.id],
    );
  }

  // Update last reminder time
  Future<int> updateLastReminderTime(String id, DateTime reminderTime) async {
    final db = await database;
    return await db.update(
      tableTodos,
      {'lastReminderAt': reminderTime.toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Delete
  Future<int> deleteTodo(String id) async {
    final db = await database;
    return await db.delete(
      tableTodos,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Delete completed todos
  Future<int> deleteCompletedTodos() async {
    final db = await database;
    return await db.delete(
      tableTodos,
      where: 'isCompleted = 1',
    );
  }

  // Get statistics
  Future<Map<String, dynamic>> getTodoStats() async {
    final db = await database;
    final totalResult = await db.rawQuery('SELECT COUNT(*) as count FROM $tableTodos');
    final completedResult = await db.rawQuery('SELECT COUNT(*) as count FROM $tableTodos WHERE isCompleted = 1');
    final pendingResult = await db.rawQuery('SELECT COUNT(*) as count FROM $tableTodos WHERE isCompleted = 0');
    final remindersResult = await db.rawQuery('SELECT COUNT(*) as count FROM $tableTodos WHERE reminderEnabled = 1 AND isCompleted = 0');

    // Priority counts
    final highPriorityResult = await db.rawQuery('SELECT COUNT(*) as count FROM $tableTodos WHERE priority = ? AND isCompleted = 0', [TodoPriority.high.index]);
    final mediumPriorityResult = await db.rawQuery('SELECT COUNT(*) as count FROM $tableTodos WHERE priority = ? AND isCompleted = 0', [TodoPriority.medium.index]);
    final lowPriorityResult = await db.rawQuery('SELECT COUNT(*) as count FROM $tableTodos WHERE priority = ? AND isCompleted = 0', [TodoPriority.low.index]);

    return {
      'total': totalResult.first['count'] as int,
      'completed': completedResult.first['count'] as int,
      'pending': pendingResult.first['count'] as int,
      'withReminders': remindersResult.first['count'] as int,
      'highPriority': highPriorityResult.first['count'] as int,
      'mediumPriority': mediumPriorityResult.first['count'] as int,
      'lowPriority': lowPriorityResult.first['count'] as int,
    };
  }

  // Filter by priority
  Future<List<Todo>> getTodosByPriority(TodoPriority priority) async {
    final db = await database;
    final maps = await db.query(
      tableTodos,
      where: 'priority = ?',
      whereArgs: [priority.index],
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Search todos by text (title, description, categories, tags)
  Future<List<Todo>> searchTodos(String query) async {
    final db = await database;
    final searchPattern = '%$query%';
    final maps = await db.query(
      tableTodos,
      where: 'title LIKE ? OR description LIKE ? OR categories LIKE ? OR tags LIKE ?',
      whereArgs: [searchPattern, searchPattern, searchPattern, searchPattern],
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Filter by category
  Future<List<Todo>> getTodosByCategory(String category) async {
    final db = await database;
    final maps = await db.query(
      tableTodos,
      where: 'categories LIKE ?',
      whereArgs: ['%$category%'],
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Get all unique categories
  Future<List<String>> getAllCategories() async {
    final db = await database;
    final results = await db.rawQuery('''
      SELECT DISTINCT TRIM(value) as category
      FROM $tableTodos,
           json_each('["' || REPLACE(categories, ',', '","') || '"]')
      WHERE category != ''
      ORDER BY category
    ''');

    return results.map((row) => row['category'] as String).toList();
  }

  // Get all unique tags
  Future<List<String>> getAllTags() async {
    final db = await database;
    final results = await db.rawQuery('''
      SELECT DISTINCT TRIM(value) as tag
      FROM $tableTodos,
           json_each('["' || REPLACE(tags, ',', '","') || '"]')
      WHERE tag != ''
      ORDER BY tag
    ''');

    return results.map((row) => row['tag'] as String).toList();
  }

  // Advanced filtering
  Future<List<Todo>> getTodosWithDueDates() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableTodos,
      where: 'dueDate IS NOT NULL',
      orderBy: 'dueDate ASC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  Future<List<Todo>> getFilteredTodos({
    bool? isCompleted,
    TodoPriority? priority,
    String? category,
    String? tag,
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
    bool? hasDueDate,
  }) async {
    final db = await database;

    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (isCompleted != null) {
      whereClauses.add('isCompleted = ?');
      whereArgs.add(isCompleted ? 1 : 0);
    }

    if (priority != null) {
      whereClauses.add('priority = ?');
      whereArgs.add(priority.index);
    }

    if (category != null && category.isNotEmpty) {
      whereClauses.add('categories LIKE ?');
      whereArgs.add('%$category%');
    }

    if (tag != null && tag.isNotEmpty) {
      whereClauses.add('tags LIKE ?');
      whereArgs.add('%$tag%');
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClauses.add('(title LIKE ? OR description LIKE ? OR categories LIKE ? OR tags LIKE ?)');
      final searchPattern = '%$searchQuery%';
      whereArgs.addAll([searchPattern, searchPattern, searchPattern, searchPattern]);
    }

    if (startDate != null) {
      whereClauses.add('createdAt >= ?');
      whereArgs.add(startDate.toIso8601String());
    }

    if (endDate != null) {
      whereClauses.add('createdAt <= ?');
      whereArgs.add(endDate.toIso8601String());
    }

    if (hasDueDate != null) {
      if (hasDueDate) {
        whereClauses.add('dueDate IS NOT NULL');
      } else {
        whereClauses.add('dueDate IS NULL');
      }
    }

    final whereClause = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;

    final maps = await db.query(
      tableTodos,
      where: whereClause,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'priority DESC, createdAt DESC', // Higher priority first
    );

    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Get all templates
  Future<List<Todo>> getAllTemplates() async {
    final db = await database;
    final maps = await db.query(
      tableTodos,
      where: 'isTemplate = 1',
      orderBy: 'templateName ASC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Get recurring todos that need new instances
  Future<List<Todo>> getRecurringTodosNeedingInstances() async {
    final db = await database;
    final maps = await db.query(
      tableTodos,
      where: 'recurrenceType > 0 AND isTemplate = 0',
      orderBy: 'createdAt ASC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Get child instances of a recurring todo
  Future<List<Todo>> getRecurringInstances(String parentId) async {
    final db = await database;
    final maps = await db.query(
      tableTodos,
      where: 'parentId = ?',
      whereArgs: [parentId],
      orderBy: 'dueDate ASC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Get sub-tasks of a todo
  Future<List<Todo>> getSubTasks(String parentTodoId) async {
    final db = await database;
    final maps = await db.query(
      tableTodos,
      where: 'parentTodoId = ?',
      whereArgs: [parentTodoId],
      orderBy: 'hierarchyLevel ASC, createdAt ASC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Get root todos (no parent)
  Future<List<Todo>> getRootTodos() async {
    final db = await database;
    final maps = await db.query(
      tableTodos,
      where: 'parentTodoId IS NULL AND isTemplate = 0',
      orderBy: 'priority DESC, createdAt DESC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  // Get todo hierarchy (recursive)
  Future<List<Todo>> getTodoHierarchy(String rootTodoId) async {
    final db = await database;

    // Get the root todo
    final rootMaps = await db.query(
      tableTodos,
      where: 'id = ?',
      whereArgs: [rootTodoId],
    );

    if (rootMaps.isEmpty) return [];

    final hierarchy = <Todo>[];
    final rootTodo = Todo.fromMap(rootMaps.first);
    hierarchy.add(rootTodo);

    // Recursively get all descendants
    await _getDescendants(db, rootTodoId, hierarchy, 1);

    return hierarchy;
  }

  Future<void> _getDescendants(Database db, String parentId, List<Todo> hierarchy, int depth) async {
    final maps = await db.query(
      tableTodos,
      where: 'parentTodoId = ?',
      whereArgs: [parentId],
      orderBy: 'createdAt ASC',
    );

    for (final map in maps) {
      final todo = Todo.fromMap(map);
      hierarchy.add(todo);

      // Recursively get children (limit depth to prevent infinite loops)
      if (depth < 10) {
        await _getDescendants(db, todo.id, hierarchy, depth + 1);
      }
    }
  }

  // Close database
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
