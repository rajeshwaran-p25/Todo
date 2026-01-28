import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/todo.dart';
import '../database/database_helper.dart';

class BackupService {
  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Export data to JSON
  Future<String> exportToJson() async {
    try {
      final todos = await _databaseHelper.getAllTodos();
      final stats = await _databaseHelper.getTodoStats();

      final exportData = {
        'version': '1.2.0',
        'exportDate': DateTime.now().toIso8601String(),
        'stats': stats,
        'todos': todos.map((todo) => todo.toMap()).toList(),
      };

      return jsonEncode(exportData);
    } catch (e) {
      throw Exception('Failed to export data: $e');
    }
  }

  // Export data to CSV
  Future<String> exportToCsv() async {
    try {
      final todos = await _databaseHelper.getAllTodos();

      final headers = [
        'ID',
        'Title',
        'Description',
        'Completed',
        'Created Date',
        'Due Date',
        'Reminder Enabled',
        'Reminder Interval (min)',
        'Last Reminder',
        'Priority',
        'Categories',
        'Tags',
        'Recurrence Type',
        'Recurrence Interval',
        'Recurrence End Date',
        'Recurrence Week Days',
        'Recurrence Day of Month',
        'Is Template',
        'Template Name',
        'Parent ID'
      ];

      final rows = todos.map((todo) => [
        todo.id,
        todo.title,
        todo.description ?? '',
        todo.isCompleted.toString(),
        todo.createdAt.toIso8601String(),
        todo.dueDate?.toIso8601String() ?? '',
        todo.reminderEnabled.toString(),
        todo.reminderIntervalMinutes.toString(),
        todo.lastReminderAt?.toIso8601String() ?? '',
        todo.priority.name,
        todo.categories.join(';'),
        todo.tags.join(';'),
        todo.recurrenceType.name,
        todo.recurrenceInterval.toString(),
        todo.recurrenceEndDate?.toIso8601String() ?? '',
        todo.recurrenceWeekDays?.map((d) => d.name).join(';') ?? '',
        todo.recurrenceDayOfMonth?.toString() ?? '',
        todo.isTemplate.toString(),
        todo.templateName ?? '',
        todo.parentId ?? '',
      ]);

      final csvContent = [headers, ...rows]
          .map((row) => row.map(_escapeCsvField).join(','))
          .join('\n');

      return csvContent;
    } catch (e) {
      throw Exception('Failed to export to CSV: $e');
    }
  }

  String _escapeCsvField(String field) {
    if (field.contains(',') || field.contains('"') || field.contains('\n')) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }

  // Save backup to file
  Future<String> saveBackup({String format = 'json'}) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${directory.path}/backups');

      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final fileName = 'todo_backup_$timestamp.${format == 'json' ? 'json' : 'csv'}';
      final filePath = '${backupDir.path}/$fileName';

      final content = format == 'json' ? await exportToJson() : await exportToCsv();
      final file = File(filePath);
      await file.writeAsString(content);

      return filePath;
    } catch (e) {
      throw Exception('Failed to save backup: $e');
    }
  }

  // Import from JSON
  Future<int> importFromJson(String jsonContent) async {
    try {
      final data = jsonDecode(jsonContent);
      final todosData = data['todos'] as List<dynamic>;

      int importedCount = 0;
      for (final todoData in todosData) {
        try {
          final todo = Todo.fromMap(todoData as Map<String, dynamic>);
          await _databaseHelper.insertTodo(todo);
          importedCount++;
        } catch (e) {
          // Skip invalid todos but continue with others
          print('Skipping invalid todo: $e');
        }
      }

      return importedCount;
    } catch (e) {
      throw Exception('Failed to import JSON: $e');
    }
  }

  // Import from CSV
  Future<int> importFromCsv(String csvContent) async {
    try {
      final lines = csvContent.split('\n');
      if (lines.isEmpty) return 0;

      final headers = _parseCsvLine(lines.first);
      int importedCount = 0;

      for (int i = 1; i < lines.length; i++) {
        if (lines[i].trim().isEmpty) continue;

        try {
          final values = _parseCsvLine(lines[i]);
          if (values.length != headers.length) continue;

          final todoData = Map<String, dynamic>.fromIterables(headers, values);
          final todo = Todo.fromMap(todoData);
          await _databaseHelper.insertTodo(todo);
          importedCount++;
        } catch (e) {
          // Skip invalid lines but continue with others
          print('Skipping invalid CSV line: $e');
        }
      }

      return importedCount;
    } catch (e) {
      throw Exception('Failed to import CSV: $e');
    }
  }

  List<String> _parseCsvLine(String line) {
    final result = <String>[];
    bool inQuotes = false;
    String current = '';

    for (int i = 0; i < line.length; i++) {
      final char = line[i];

      if (char == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          // Escaped quote
          current += '"';
          i++; // Skip next quote
        } else {
          // Toggle quote state
          inQuotes = !inQuotes;
        }
      } else if (char == ',' && !inQuotes) {
        // Field separator
        result.add(current);
        current = '';
      } else {
        current += char;
      }
    }

    result.add(current); // Add last field
    return result;
  }

  // Load backup from file
  Future<int> loadBackup(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Backup file does not exist');
      }

      final content = await file.readAsString();

      if (filePath.endsWith('.json')) {
        return await importFromJson(content);
      } else if (filePath.endsWith('.csv')) {
        return await importFromCsv(content);
      } else {
        throw Exception('Unsupported file format');
      }
    } catch (e) {
      throw Exception('Failed to load backup: $e');
    }
  }

  // Get backup file info
  Future<List<Map<String, dynamic>>> getBackupFiles() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${directory.path}/backups');

      if (!await backupDir.exists()) {
        return [];
      }

      final files = await backupDir.list().toList();
      final backupFiles = <Map<String, dynamic>>[];

      for (final file in files) {
        if (file is File && (file.path.endsWith('.json') || file.path.endsWith('.csv'))) {
          final stat = await file.stat();
          backupFiles.add({
            'path': file.path,
            'name': file.uri.pathSegments.last,
            'size': stat.size,
            'modified': stat.modified,
            'format': file.path.endsWith('.json') ? 'JSON' : 'CSV',
          });
        }
      }

      // Sort by modification date (newest first)
      backupFiles.sort((a, b) => (b['modified'] as DateTime).compareTo(a['modified'] as DateTime));

      return backupFiles;
    } catch (e) {
      throw Exception('Failed to get backup files: $e');
    }
  }

  // Delete backup file
  Future<void> deleteBackup(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      throw Exception('Failed to delete backup: $e');
    }
  }
}
