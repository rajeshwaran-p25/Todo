import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/todo.dart';

// Custom intents for keyboard shortcuts
class AddTodoIntent extends Intent {}
class OpenThemeSettingsIntent extends Intent {}
class DeleteCompletedIntent extends Intent {}
class CheckRemindersIntent extends Intent {}
class EditTodoIntent extends Intent {}
class ToggleTodoIntent extends Intent {}
class DeleteTodoIntent extends Intent {}

class KeyboardShortcutsService {
  static final KeyboardShortcutsService _instance = KeyboardShortcutsService._internal();
  factory KeyboardShortcutsService() => _instance;
  KeyboardShortcutsService._internal();

  // Callback functions
  VoidCallback? onAddTodo;
  VoidCallback? onOpenThemeSettings;
  VoidCallback? onDeleteCompleted;
  VoidCallback? onCheckReminders;
  Function(String)? onDeleteTodo;
  Function(Todo)? onEditTodo;
  Function(String)? onToggleTodo;

  // Selected todo for actions
  Todo? selectedTodo;
  String? selectedTodoId;

  Map<ShortcutActivator, Intent> get shortcuts => {
    // Add new todo
    const SingleActivator(LogicalKeyboardKey.keyN, control: true): AddTodoIntent(),

    // Open theme settings
    const SingleActivator(LogicalKeyboardKey.keyT, control: true): OpenThemeSettingsIntent(),

    // Delete completed todos
    const SingleActivator(LogicalKeyboardKey.keyD, control: true, shift: true): DeleteCompletedIntent(),

    // Check reminders manually
    const SingleActivator(LogicalKeyboardKey.keyR, control: true): CheckRemindersIntent(),

    // Edit selected todo
    const SingleActivator(LogicalKeyboardKey.enter): EditTodoIntent(),

    // Toggle selected todo
    const SingleActivator(LogicalKeyboardKey.space): ToggleTodoIntent(),

    // Delete selected todo
    const SingleActivator(LogicalKeyboardKey.delete): DeleteTodoIntent(),
  };

  // Set selected todo for keyboard actions
  void setSelectedTodo(Todo? todo) {
    selectedTodo = todo;
    selectedTodoId = todo?.id;
  }

  // Clear selection
  void clearSelection() {
    selectedTodo = null;
    selectedTodoId = null;
  }
}
