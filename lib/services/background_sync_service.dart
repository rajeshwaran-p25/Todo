import 'dart:io';
import 'dart:async';
import 'package:workmanager/workmanager.dart';
import 'calendar_sync_service.dart';

class BackgroundSyncService {
  static final BackgroundSyncService _instance = BackgroundSyncService._internal();
  factory BackgroundSyncService() => _instance;
  BackgroundSyncService._internal();

  static const String _syncTaskName = 'calendar_sync_task';
  static const String _syncTaskTag = 'calendar_sync';
  
  Timer? _syncTimer;
  bool _isRunning = false;
  static const Duration _syncInterval = Duration(minutes: 15);

  bool get isSupported => true;

  Future<void> initialize() async {
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        await Workmanager().initialize(
          callbackDispatcher,
          isInDebugMode: false,
        );
        print('BackgroundSyncService: WorkManager initialized for mobile');
      } catch (e) {
        print('BackgroundSyncService: Error initializing WorkManager - $e');
      }
    } else {
      print('BackgroundSyncService: Using Timer-based sync for ${Platform.operatingSystem}');
    }
  }

  Future<void> schedulePeriodicSync() async {
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        await Workmanager().registerPeriodicTask(
          _syncTaskName,
          _syncTaskTag,
          frequency: _syncInterval,
          constraints: Constraints(
            networkType: NetworkType.connected,
          ),
          existingWorkPolicy: ExistingWorkPolicy.replace,
        );
        print('BackgroundSyncService: WorkManager periodic sync scheduled (every 15 minutes)');
      } catch (e) {
        print('BackgroundSyncService: Error scheduling WorkManager sync - $e');
      }
    } else {
      if (_isRunning) {
        print('BackgroundSyncService: Timer already running');
        return;
      }

      _isRunning = true;
      _syncTimer = Timer.periodic(_syncInterval, (timer) async {
        print('BackgroundSyncService: Timer triggered sync at ${DateTime.now()}');
        await syncNow();
      });
      print('BackgroundSyncService: Timer-based auto-sync enabled (every 15 minutes)');
      
      await syncNow();
    }
  }

  Future<void> cancelPeriodicSync() async {
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        await Workmanager().cancelByUniqueName(_syncTaskName);
        print('BackgroundSyncService: WorkManager sync cancelled');
      } catch (e) {
        print('BackgroundSyncService: Error cancelling WorkManager sync - $e');
      }
    } else {
      _syncTimer?.cancel();
      _syncTimer = null;
      _isRunning = false;
      print('BackgroundSyncService: Timer-based sync cancelled');
    }
  }

  Future<void> syncNow() async {
    try {
      final syncService = CalendarSyncService();
      await syncService.syncAllCalendars();
      print('BackgroundSyncService: Sync completed at ${DateTime.now()}');
    } catch (e) {
      print('BackgroundSyncService: Error during sync - $e');
    }
  }
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      print('BackgroundSyncService: Executing background sync task');
      final syncService = CalendarSyncService();
      await syncService.syncAllCalendars();
      print('BackgroundSyncService: Background sync completed');
      return Future.value(true);
    } catch (e) {
      print('BackgroundSyncService: Error in background task - $e');
      return Future.value(false);
    }
  });
}
