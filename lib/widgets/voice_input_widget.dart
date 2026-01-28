import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';

class VoiceInputWidget extends StatefulWidget {
  const VoiceInputWidget({super.key});

  @override
  State<VoiceInputWidget> createState() => _VoiceInputWidgetState();
}

class _VoiceInputWidgetState extends State<VoiceInputWidget> {
  bool _isListening = false;
  String _currentText = '';
  String _statusText = 'Tap the microphone to start';

  @override
  void initState() {
    super.initState();
    _initializeVoiceInput();
  }

  Future<void> _initializeVoiceInput() async {
    final provider = context.read<TodoProvider>();
    await provider.initializeVoiceInput();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodoProvider>();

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
                  Icons.mic,
                  color: _isListening ? Colors.red : Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: AppConstants.smallPadding),
                Text(
                  'Voice Input',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _isListening
                        ? Colors.red.withOpacity(0.1)
                        : Theme.of(context).colorScheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _isListening ? 'Listening...' : 'Ready',
                    style: TextStyle(
                      color: _isListening ? Colors.red : Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.defaultPadding),

            // Status and current text
            Container(
              padding: const EdgeInsets.all(AppConstants.smallPadding),
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).colorScheme.outline),
                borderRadius: BorderRadius.circular(AppConstants.borderRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _statusText,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 14,
                    ),
                  ),
                  if (_currentText.isNotEmpty) ...[
                    const SizedBox(height: AppConstants.smallPadding),
                    Text(
                      _currentText,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: AppConstants.defaultPadding),

            // Control buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: provider.isVoiceListening ? null : _startListening,
                    icon: Icon(_isListening ? Icons.mic_off : Icons.mic),
                    label: Text(_isListening ? 'Listening...' : 'Start Listening'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isListening ? Colors.red : Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                if (_isListening) ...[
                  const SizedBox(width: AppConstants.smallPadding),
                  ElevatedButton.icon(
                    onPressed: _stopListening,
                    icon: const Icon(Icons.stop),
                    label: const Text('Stop'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ],
            ),

            if (_currentText.isNotEmpty) ...[
              const SizedBox(height: AppConstants.smallPadding),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _createTodoFromVoice,
                      icon: const Icon(Icons.add_task),
                      label: const Text('Create Todo'),
                    ),
                  ),
                  const SizedBox(width: AppConstants.smallPadding),
                  OutlinedButton.icon(
                    onPressed: _clearText,
                    icon: const Icon(Icons.clear),
                    label: const Text('Clear'),
                  ),
                ],
              ),
            ],

            // Tips
            const SizedBox(height: AppConstants.defaultPadding),
            Container(
              padding: const EdgeInsets.all(AppConstants.smallPadding),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.5),
                borderRadius: BorderRadius.circular(AppConstants.borderRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Voice Commands Examples:',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '• "Create a high priority task for tomorrow"',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '• "Add shopping item to buy milk"',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '• "New work meeting on Friday"',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startListening() async {
    setState(() {
      _isListening = true;
      _statusText = 'Listening... Speak your todo';
      _currentText = '';
    });

    try {
      await context.read<TodoProvider>().startVoiceListening(
        onResult: (text) {
          if (mounted) {
            setState(() {
              _currentText = text;
              _statusText = 'Heard: "$text"';
            });
          }
        },
        onPartialResult: (partialText) {
          if (mounted) {
            setState(() {
              _currentText = partialText;
              _statusText = 'Listening... "$partialText"';
            });
          }
        },
        onStarted: () {
          if (mounted) {
            setState(() {
              _isListening = true;
              _statusText = 'Listening...';
            });
          }
        },
        onStopped: () {
          if (mounted) {
            setState(() {
              _isListening = false;
              _statusText = _currentText.isNotEmpty
                  ? 'Finished listening. Tap "Create Todo" to save.'
                  : 'Listening stopped. Try speaking again.';
            });
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() {
              _isListening = false;
              _statusText = 'Error: $error';
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Voice input error: $error')),
            );
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isListening = false;
          _statusText = 'Failed to start listening';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start voice input: $e')),
        );
      }
    }
  }

  Future<void> _stopListening() async {
    await context.read<TodoProvider>().stopVoiceListening();
    setState(() {
      _isListening = false;
      _statusText = _currentText.isNotEmpty
          ? 'Ready to create todo from voice input'
          : 'Listening stopped';
    });
  }

  Future<void> _createTodoFromVoice() async {
    if (_currentText.isEmpty) return;

    try {
      final parsedData = context.read<TodoProvider>().parseVoiceCommand(_currentText);

      // Create the todo
      final todoId = await context.read<TodoProvider>().addTodoFromParsedData(parsedData);

      if (todoId != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Todo created from voice input!')),
        );
        setState(() {
          _currentText = '';
          _statusText = 'Todo created! Tap microphone to create another.';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create todo: $e')),
        );
      }
    }
  }

  void _clearText() {
    setState(() {
      _currentText = '';
      _statusText = 'Text cleared. Tap microphone to start over.';
    });
  }
}
