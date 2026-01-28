import 'dart:io' show Platform;
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

class VoiceInputService {
  static final VoiceInputService _instance = VoiceInputService._internal();
  factory VoiceInputService() => _instance;
  VoiceInputService._internal();

  final SpeechToText _speechToText = SpeechToText();
  bool _isInitialized = false;
  bool _isListening = false;
  bool _speechEnabled = false;

  // Callbacks
  Function(String)? onResult;
  Function(String)? onPartialResult;
  Function()? onListeningStarted;
  Function()? onListeningStopped;
  Function(String)? onError;

  Future<bool> initialize() async {
    if (_isInitialized) return true;

     if (Platform.isWindows) {
       _speechEnabled = false;
       _isInitialized = true;
       return false;
     }

    try {
      _speechEnabled = await _speechToText.initialize(
        onError: (error) => onError?.call(error.errorMsg),
        onStatus: (status) {
          if (status == 'listening') {
            _isListening = true;
            onListeningStarted?.call();
          } else if (status == 'notListening') {
            _isListening = false;
            onListeningStopped?.call();
          }
        },
      );
      _isInitialized = true;
      return _speechEnabled;
    } catch (e) {
      print('Error initializing speech to text: $e');
      return false;
    }
  }

  Future<bool> startListening({
    String localeId = 'en_US',
    int listenDuration = 30, // seconds
  }) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) return false;
    }

    if (_isListening) return true;

    try {
      return await _speechToText.listen(
        onResult: _onSpeechResult,
        localeId: localeId,
        listenMode: ListenMode.dictation,
        partialResults: true,
      );
    } catch (e) {
      print('Error starting speech listening: $e');
      onError?.call('Failed to start listening: $e');
      return false;
    }
  }

  Future<void> stopListening() async {
    if (!_isListening) return;

    try {
      await _speechToText.stop();
      _isListening = false;
      onListeningStopped?.call();
    } catch (e) {
      print('Error stopping speech listening: $e');
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    final recognizedWords = result.recognizedWords;

    if (result.finalResult) {
      onResult?.call(recognizedWords);
    } else {
      onPartialResult?.call(recognizedWords);
    }
  }

  // Get available locales
  Future<List<LocaleName>> getAvailableLocales() async {
    if (!_isInitialized) await initialize();
    return await _speechToText.locales();
  }

  // Check if speech recognition is available
  Future<bool> isAvailable() async {
    if (!_isInitialized) await initialize();
    return _speechToText.isAvailable;
  }

  // Get current listening status
  bool get isListening => _isListening;
  bool get speechEnabled => _speechEnabled;

  // Parse voice commands for todo creation
  Map<String, dynamic> parseTodoCommand(String command) {
    final lowerCommand = command.toLowerCase();

    // Initialize result
    final result = {
      'title': '',
      'description': '',
      'priority': 'medium',
      'categories': <String>[],
      'hasDueDate': false,
      'dueDate': null,
      'reminderEnabled': false,
    };

    // Extract title (usually the main part)
    result['title'] = _extractTitle(lowerCommand);

    // Check for priority keywords
    if (lowerCommand.contains('high priority') || lowerCommand.contains('urgent')) {
      result['priority'] = 'high';
    } else if (lowerCommand.contains('low priority') || lowerCommand.contains('whenever')) {
      result['priority'] = 'low';
    }

    // Check for categories
    final categories = _extractCategories(lowerCommand);
    result['categories'] = categories;

    // Check for due dates
    final dueDate = _extractDueDate(lowerCommand);
    if (dueDate != null) {
      result['hasDueDate'] = true;
      result['dueDate'] = dueDate;
    }

    // Check for reminders
    if (lowerCommand.contains('remind') || lowerCommand.contains('reminder') ||
        lowerCommand.contains('notify')) {
      result['reminderEnabled'] = true;
    }

    // Extract description (any remaining text after title)
    result['description'] = _extractDescription(lowerCommand, result['title'] as String);

    return result;
  }

  String _extractTitle(String command) {
    // Remove common prefixes
    var title = command
        .replaceAll(RegExp(r'^(add|create|make|new)\s+'), '')
        .replaceAll(RegExp(r'^(a|an|the)\s+'), '')
        .replaceAll(RegExp(r'\s+(task|todo|item)$'), '')
        .trim();

    // Try to extract main subject (usually before prepositions or keywords)
    final stopWords = ['for', 'with', 'at', 'on', 'by', 'in', 'high', 'low', 'priority'];
    for (final stopWord in stopWords) {
      final index = title.indexOf(' $stopWord ');
      if (index != -1) {
        title = title.substring(0, index);
        break;
      }
    }

    return title.isNotEmpty ? title : command.trim();
  }

  List<String> _extractCategories(String command) {
    final categories = <String>[];

    // Common category keywords
    final categoryKeywords = {
      'work': ['work', 'office', 'job', 'professional'],
      'personal': ['personal', 'home', 'family'],
      'shopping': ['shopping', 'buy', 'purchase', 'store'],
      'health': ['health', 'medical', 'doctor', 'exercise'],
      'finance': ['finance', 'money', 'bank', 'budget'],
      'learning': ['learn', 'study', 'course', 'education'],
    };

    for (final entry in categoryKeywords.entries) {
      for (final keyword in entry.value) {
        if (command.contains(keyword)) {
          categories.add(entry.key);
          break;
        }
      }
    }

    return categories.toSet().toList(); // Remove duplicates
  }

  DateTime? _extractDueDate(String command) {
    final now = DateTime.now();

    // Today
    if (command.contains('today')) {
      return DateTime(now.year, now.month, now.day, 23, 59); // End of today
    }

    // Tomorrow
    if (command.contains('tomorrow')) {
      final tomorrow = now.add(const Duration(days: 1));
      return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 23, 59);
    }

    // This week
    if (command.contains('this week') || command.contains('end of week')) {
      final daysUntilSaturday = 6 - now.weekday; // Saturday = 6
      final saturday = now.add(Duration(days: daysUntilSaturday));
      return DateTime(saturday.year, saturday.month, saturday.day, 23, 59);
    }

    // Next week
    if (command.contains('next week')) {
      final daysUntilNextSaturday = 13 - now.weekday;
      final nextSaturday = now.add(Duration(days: daysUntilNextSaturday));
      return DateTime(nextSaturday.year, nextSaturday.month, nextSaturday.day, 23, 59);
    }

    return null;
  }

  String _extractDescription(String fullCommand, String title) {
    // Try to extract additional context after the title
    final titleIndex = fullCommand.indexOf(title.toLowerCase());
    if (titleIndex != -1) {
      final afterTitle = fullCommand.substring(titleIndex + title.length).trim();
      // Remove common trailing words
      final cleaned = afterTitle
          .replaceAll(RegExp(r'^(for|with|at|on|by|in)\s+'), '')
          .replaceAll(RegExp(r'\s+(high|low|priority)$'), '')
          .trim();

      return cleaned.isNotEmpty ? cleaned : '';
    }

    return '';
  }

  // Clean up resources
  void dispose() {
    stopListening();
  }
}
