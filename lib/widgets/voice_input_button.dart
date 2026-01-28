import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';

class VoiceInputButton extends StatefulWidget {
  const VoiceInputButton({super.key});

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton> {
  bool _isListening = false;
  String _currentText = '';
  bool _isVisible = true; // Show by default, hide if not available

  @override
  void initState() {
    super.initState();
    _initializeVoiceInput();
  }

  Future<void> _initializeVoiceInput() async {
    try {
      final provider = context.read<TodoProvider>();
      await provider.initializeVoiceInput();
      if (mounted) {
        setState(() => _isVisible = provider.isVoiceAvailable);
      }
    } catch (e) {
      // If voice input fails to initialize, hide the button
      if (mounted) {
        setState(() => _isVisible = false);
      }
      debugPrint('Voice input initialization failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) return const SizedBox.shrink();

    return Consumer<TodoProvider>(
      builder: (context, provider, child) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 80), // Above main FAB
          child: FloatingActionButton(
            onPressed: _isListening ? _stopListening : _startListening,
            backgroundColor: _isListening ? Colors.red : Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            tooltip: _isListening ? 'Stop Voice Input' : 'Voice Input',
            child: Icon(
              _isListening ? Icons.mic_off : Icons.mic,
              size: 28,
            ),
          ),
        );
      },
    );
  }

  Future<void> _startListening() async {
    if (!mounted) return;

    setState(() {
      _isListening = true;
      _currentText = '';
    });

    try {
      await context.read<TodoProvider>().startVoiceListening(
        onResult: (text) {
          if (mounted) {
            setState(() => _currentText = text);
            _showVoiceSnackBar(text);
          }
        },
        onPartialResult: (partialText) {
          if (mounted) {
            setState(() => _currentText = partialText);
          }
        },
        onStarted: () {
          if (mounted) {
            setState(() => _isListening = true);
            _showVoiceSnackBar('Listening...');
          }
        },
        onStopped: () async {
          if (mounted) {
            setState(() => _isListening = false);
            if (_currentText.isNotEmpty) {
              await _createTodoFromVoice();
              _showVoiceSnackBar('Todo created: "$_currentText"');
            } else {
              _showVoiceSnackBar('Voice input cancelled');
            }
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() => _isListening = false);
            _showVoiceSnackBar('Voice error: $error');
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isListening = false);
        _showVoiceSnackBar('Failed to start voice input: $e');
      }
    }
  }

  Future<void> _stopListening() async {
    await context.read<TodoProvider>().stopVoiceListening();
    setState(() => _isListening = false);
  }

  Future<void> _createTodoFromVoice() async {
    if (_currentText.isEmpty) return;

    try {
      final parsedData = await context.read<TodoProvider>().parseVoiceCommand(_currentText);
      if (parsedData != null) {
        await context.read<TodoProvider>().addTodoFromParsedData(parsedData);
      }
    } catch (e) {
      if (mounted) {
        _showVoiceSnackBar('Error creating todo: $e');
      }
    }
  }

  void _showVoiceSnackBar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.mic, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        duration: const Duration(seconds: 3),
        action: _currentText.isNotEmpty && !_isListening
            ? SnackBarAction(
                label: 'Edit',
                onPressed: () => _showVoiceEditDialog(),
              )
            : null,
      ),
    );
  }

  void _showVoiceEditDialog() {
    final controller = TextEditingController(text: _currentText);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Voice Todo'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Todo text',
            hintText: 'Edit what was heard',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final editedText = controller.text.trim();
              if (editedText.isNotEmpty) {
                setState(() => _currentText = editedText);
                await _createTodoFromVoice();
              }
              if (mounted) {
                Navigator.of(context).pop();
              }
            },
            child: const Text('Create Todo'),
          ),
        ],
      ),
    );
  }
}
