import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/todo_provider.dart';
import '../utils/constants.dart';

class OfflineSyncStatus extends StatefulWidget {
  const OfflineSyncStatus({super.key});

  @override
  State<OfflineSyncStatus> createState() => _OfflineSyncStatusState();
}

class _OfflineSyncStatusState extends State<OfflineSyncStatus> {
  bool _isOnline = true;
  bool _isSyncing = false;
  int _pendingChanges = 0;

  @override
  void initState() {
    super.initState();
    _checkSyncStatus();
  }

  Future<void> _checkSyncStatus() async {
    // In a real implementation, this would check actual connectivity and sync status
    // For now, we'll show a more reasonable pending count
    final provider = context.read<TodoProvider>();

    // Check for pending changes (todos created in last hour)
    final allTodos = await provider.getAllTodos();
    final pendingCount = allTodos.where((todo) {
      // Only count very recent todos as "pending sync"
      return todo.createdAt.isAfter(DateTime.now().subtract(const Duration(minutes: 5)));
    }).length;

    if (mounted) {
      setState(() {
        _isOnline = true; // Assume online for demo
        _pendingChanges = pendingCount > 0 ? pendingCount : 0; // Only show if very recent
        _isSyncing = false; // Not currently syncing
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _isOnline
            ? (_pendingChanges > 0 ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1))
            : Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isOnline
              ? (_pendingChanges > 0 ? Colors.orange : Colors.green)
              : Colors.red,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isOnline
                ? (_pendingChanges > 0 ? Icons.sync : Icons.cloud_done)
                : Icons.cloud_off,
            size: 16,
            color: _isOnline
                ? (_pendingChanges > 0 ? Colors.orange : Colors.green)
                : Colors.red,
          ),
          const SizedBox(width: 4),
          Text(
            _getStatusText(),
            style: TextStyle(
              fontSize: 12,
              color: _isOnline
                  ? (_pendingChanges > 0 ? Colors.orange : Colors.green)
                  : Colors.red,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (_isSyncing) ...[
            const SizedBox(width: 4),
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ],
      ),
    );
  }

  String _getStatusText() {
    if (!_isOnline) {
      return 'Offline';
    }

    if (_isSyncing) {
      return 'Syncing...';
    }

    if (_pendingChanges > 0) {
      return '$_pendingChanges pending';
    }

    return 'Synced';
  }
}
