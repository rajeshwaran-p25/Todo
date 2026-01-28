import 'package:flutter/material.dart';
import '../models/calendar_event.dart';
import '../services/calendar_sync_service.dart';
import '../utils/constants.dart';

class CalendarProviderSettings extends StatefulWidget {
  const CalendarProviderSettings({super.key});

  @override
  State<CalendarProviderSettings> createState() => _CalendarProviderSettingsState();
}

class _CalendarProviderSettingsState extends State<CalendarProviderSettings> {
  final CalendarSyncService _syncService = CalendarSyncService();
  bool _isLoading = false;
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _initializeService();
  }

  Future<void> _initializeService() async {
    setState(() => _isLoading = true);
    await _syncService.initialize();
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Calendar Providers',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppConstants.smallPadding),
            Text(
              'Connect your calendar accounts to sync events and receive notifications',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppConstants.defaultPadding),

            _buildProviderCard(
              context,
              provider: CalendarProvider.google,
              icon: Icons.calendar_today,
              title: 'Google Calendar',
              description: 'Sync events from your Google Calendar',
              color: Colors.blue,
            ),
            const SizedBox(height: AppConstants.defaultPadding),

            _buildProviderCard(
              context,
              provider: CalendarProvider.outlook,
              icon: Icons.event,
              title: 'Outlook Calendar',
              description: 'Sync events from your Microsoft Outlook Calendar',
              color: Colors.orange,
            ),
            const SizedBox(height: AppConstants.defaultPadding),

            const Divider(),
            const SizedBox(height: AppConstants.defaultPadding),

            _buildSyncSection(),
            const SizedBox(height: AppConstants.defaultPadding),

            _buildNotificationSettings(),
            const SizedBox(height: AppConstants.defaultPadding),

            _buildConnectedAccountsList(),
          ],
        ),
      ),
    );
  }

  Widget _buildProviderCard(
    BuildContext context, {
    required CalendarProvider provider,
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    final isConnected = _syncService.isProviderConnected(provider);

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: AppConstants.defaultPadding),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isConnected)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Connected',
                            style: TextStyle(
                              color: Colors.green,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppConstants.smallPadding),
            if (provider == CalendarProvider.google && isConnected)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton(
                    onPressed: () => _connectProvider(provider),
                    style: FilledButton.styleFrom(
                      backgroundColor: color,
                    ),
                    child: const Text('Add account'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => _disconnectProvider(provider),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                    child: const Text('Disconnect All'),
                  ),
                ],
              )
            else if (isConnected)
              OutlinedButton(
                onPressed: () => _disconnectProvider(provider),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
                child: const Text('Disconnect All'),
              )
            else
              FilledButton(
                onPressed: () => _connectProvider(provider),
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                ),
                child: const Text('Connect'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncSection() {
    final lastSync = _syncService.lastSyncTime;
    final syncTimeText = lastSync != null
        ? 'Last synced: ${_formatSyncTime(lastSync)}'
        : 'Never synced';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.sync, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Sync Settings',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.defaultPadding),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Auto-sync every 15 minutes',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        syncTimeText,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: _isSyncing ? null : _syncNow,
                  icon: _isSyncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.sync),
                  label: Text(_isSyncing ? 'Syncing...' : 'Sync Now'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Notification Settings',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.defaultPadding),
            _buildNotificationOption(
              icon: Icons.alarm,
              title: '15 minutes before',
              subtitle: 'Get notified 15 minutes before each event',
              enabled: true,
            ),
            const SizedBox(height: AppConstants.smallPadding),
            _buildNotificationOption(
              icon: Icons.alarm_on,
              title: '5 minutes before',
              subtitle: 'Get notified 5 minutes before each event',
              enabled: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool enabled,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Icon(
          enabled ? Icons.check_circle : Icons.circle_outlined,
          color: enabled ? Colors.green : Colors.grey,
        ),
      ],
    );
  }

  Widget _buildConnectedAccountsList() {
    final accounts = _syncService.connectedAccounts.where((a) => a.isConnected).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Connected Accounts',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppConstants.defaultPadding),
            if (accounts.isEmpty)
              Text(
                'No connected accounts yet.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              )
            else
              ...accounts.map((account) => Padding(
                padding: const EdgeInsets.only(bottom: AppConstants.smallPadding),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: _getProviderColor(account.provider).withOpacity(0.1),
                      child: Icon(
                        _getProviderIcon(account.provider),
                        color: _getProviderColor(account.provider),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.displayName,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            account.email,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => _disconnectSpecificAccount(account),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                      child: const Text('Disconnect'),
                    ),
                  ],
                ),
              )),
          ],
        ),
      ),
    );
  }

  Future<void> _disconnectSpecificAccount(CalendarAccount account) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disconnect Account'),
        content: Text(
          'Disconnect ${account.email}? Your events for this account will no longer sync.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _syncService.disconnectAccount(account);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Disconnected ${account.email}'),
          ),
        );
        setState(() {});
      }
    }
  }

  Future<void> _connectProvider(CalendarProvider provider) async {
    setState(() => _isLoading = true);

    try {
      CalendarAccount? account;

      if (provider == CalendarProvider.google) {
        account = await _syncService.connectGoogleCalendar();
      } else if (provider == CalendarProvider.outlook) {
        account = await _syncService.connectOutlookCalendar();
      }

      if (mounted) {
        if (account != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Connected to ${_getProviderName(provider)}'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to connect. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _disconnectProvider(CalendarProvider provider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disconnect Calendar'),
        content: Text(
          'Are you sure you want to disconnect ${_getProviderName(provider)}? '
          'Your events will no longer sync.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _syncService.disconnectCalendar(provider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Disconnected from ${_getProviderName(provider)}'),
          ),
        );
        setState(() {});
      }
    }
  }

  Future<void> _syncNow() async {
    setState(() => _isSyncing = true);

    try {
      await _syncService.syncAllCalendars();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Calendar synced successfully'),
            backgroundColor: Colors.green,
          ),
        );
        setState(() => _isSyncing = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sync failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isSyncing = false);
      }
    }
  }

  String _getProviderName(CalendarProvider provider) {
    switch (provider) {
      case CalendarProvider.google:
        return 'Google Calendar';
      case CalendarProvider.outlook:
        return 'Outlook Calendar';
      case CalendarProvider.local:
        return 'Local Calendar';
    }
  }

  IconData _getProviderIcon(CalendarProvider provider) {
    switch (provider) {
      case CalendarProvider.google:
        return Icons.calendar_today;
      case CalendarProvider.outlook:
        return Icons.event;
      case CalendarProvider.local:
        return Icons.event_note;
    }
  }

  Color _getProviderColor(CalendarProvider provider) {
    switch (provider) {
      case CalendarProvider.google:
        return Colors.blue;
      case CalendarProvider.outlook:
        return Colors.orange;
      case CalendarProvider.local:
        return Colors.grey;
    }
  }

  String _formatSyncTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else {
      return '${difference.inDays} days ago';
    }
  }
}
