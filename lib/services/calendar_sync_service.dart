import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/calendar_event.dart';
import 'google_calendar_service.dart';
import 'google_calendar_desktop_service.dart';
import 'outlook_calendar_service.dart';
import 'notification_service.dart';

class CalendarSyncService {
  static final CalendarSyncService _instance = CalendarSyncService._internal();
  factory CalendarSyncService() => _instance;

  late final dynamic _googleService;
  final OutlookCalendarService _outlookService = OutlookCalendarService();
  final NotificationService _notificationService = NotificationService();

  CalendarSyncService._internal() {
    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      _googleService = GoogleCalendarDesktopService();
    } else {
      _googleService = GoogleCalendarService();
    }
  }

  List<CalendarAccount> _connectedAccounts = [];
  List<CalendarEvent> _cachedEvents = [];
  DateTime? _lastSyncTime;
  Timer? _syncTimer;

  bool _initialized = false;
  Future<void>? _initializing;

  static const String _accountsKey = 'calendar_accounts';
  static const String _eventsKey = 'cached_calendar_events';
  static const String _lastSyncKey = 'last_sync_time';

  Future<void> initialize() async {
    if (_initialized) return;
    _initializing ??= _doInitialize();
    await _initializing;
  }

  Future<void> _doInitialize() async {
    await _loadFromStorage();
    await _restoreConnections();
    if (_syncTimer == null) {
      startAutoSync();
    }
    _initialized = true;
  }

  Future<void> _restoreConnections() async {
    try {
      if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        final accounts = await (_googleService as GoogleCalendarDesktopService).restoreSessions();
        if (accounts.isNotEmpty) {
          for (final account in accounts) {
            final existingIndex = _connectedAccounts.indexWhere(
              (a) => a.provider == account.provider && a.id == account.id,
            );
            if (existingIndex >= 0) {
              _connectedAccounts[existingIndex] = account;
            } else {
              _connectedAccounts.add(account);
            }
          }
          await _saveToStorage();
          print('CalendarSyncService: Google Calendar connections restored');
        }
      }
    } catch (e) {
      print('Error restoring connections: $e');
    }
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final accountsJson = prefs.getString(_accountsKey);
      if (accountsJson != null) {
        final List<dynamic> accountsList = json.decode(accountsJson);
        _connectedAccounts = accountsList
            .map((json) => CalendarAccount.fromJson(json))
            .toList();
      }

      final eventsJson = prefs.getString(_eventsKey);
      if (eventsJson != null) {
        final List<dynamic> eventsList = json.decode(eventsJson);
        _cachedEvents = eventsList
            .map((json) => CalendarEvent.fromJson(json))
            .toList();
      }

      final lastSyncStr = prefs.getString(_lastSyncKey);
      if (lastSyncStr != null) {
        _lastSyncTime = DateTime.parse(lastSyncStr);
      }
    } catch (e) {
      print('Error loading calendar data from storage: $e');
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.setString(
        _accountsKey,
        json.encode(_connectedAccounts.map((a) => a.toJson()).toList()),
      );

      await prefs.setString(
        _eventsKey,
        json.encode(_cachedEvents.map((e) => e.toJson()).toList()),
      );

      if (_lastSyncTime != null) {
        await prefs.setString(_lastSyncKey, _lastSyncTime!.toIso8601String());
      }
    } catch (e) {
      print('Error saving calendar data to storage: $e');
    }
  }

  Future<CalendarAccount?> connectGoogleCalendar() async {
    try {
      final account = await _googleService.signIn();
      if (account != null) {
        final existingIndex = _connectedAccounts.indexWhere(
          (a) => a.provider == CalendarProvider.google && a.id == account.id,
        );
        if (existingIndex >= 0) {
          _connectedAccounts[existingIndex] = account;
        } else {
          _connectedAccounts.add(account);
        }
        await _saveToStorage();
        await syncAllCalendars();
      }
      return account;
    } catch (e) {
      print('Error connecting Google Calendar: $e');
      return null;
    }
  }

  Future<CalendarAccount?> connectOutlookCalendar() async {
    try {
      final account = await _outlookService.signIn();
      if (account != null) {
        _connectedAccounts.removeWhere((a) => a.provider == CalendarProvider.outlook);
        _connectedAccounts.add(account);
        await _saveToStorage();
        await syncAllCalendars();
      }
      return account;
    } catch (e) {
      print('Error connecting Outlook Calendar: $e');
      return null;
    }
  }

  Future<void> disconnectCalendar(CalendarProvider provider) async {
    try {
      if (provider == CalendarProvider.google) {
        await _googleService.signOut();
      } else if (provider == CalendarProvider.outlook) {
        await _outlookService.signOut();
      }

      _connectedAccounts.removeWhere((a) => a.provider == provider);
      _cachedEvents.removeWhere((e) => e.provider == provider);
      await _saveToStorage();
    } catch (e) {
      print('Error disconnecting calendar: $e');
    }
  }

  Future<void> disconnectAccount(CalendarAccount account) async {
    try {
      if (account.provider == CalendarProvider.google) {
        if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
          await (_googleService as GoogleCalendarDesktopService).signOutAccount(account.id);
        }
      }

      _connectedAccounts.removeWhere(
        (a) => a.provider == account.provider && a.id == account.id,
      );
      _cachedEvents.removeWhere(
        (e) => e.provider == account.provider && e.sourceAccountId == account.id,
      );
      await _saveToStorage();
    } catch (e) {
      print('Error disconnecting account: $e');
    }
  }

  Future<void> syncAllCalendars() async {
    try {
      final now = DateTime.now();
      final endDate = now.add(const Duration(days: 30));
      final allEvents = <CalendarEvent>[];

      for (final account in _connectedAccounts) {
        if (!account.isConnected) continue;

        List<CalendarEvent> events = [];
        
        if (account.provider == CalendarProvider.google) {
          if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
            events = await (_googleService as GoogleCalendarDesktopService).fetchEventsForAccount(
              account,
              startDate: now,
              endDate: endDate,
            );
          } else {
            events = await _googleService.fetchEvents(
              startDate: now,
              endDate: endDate,
            );
          }
        } else if (account.provider == CalendarProvider.outlook) {
          events = await _outlookService.fetchEvents(
            startDate: now,
            endDate: endDate,
          );
        }

        allEvents.addAll(events);
      }

      _cachedEvents = allEvents;
      _lastSyncTime = DateTime.now();
      await _saveToStorage();

      await _scheduleEventNotifications();
    } catch (e) {
      print('Error syncing calendars: $e');
    }
  }

  Future<void> _scheduleEventNotifications() async {
    for (final event in _cachedEvents) {
      if (event.startTime.isAfter(DateTime.now())) {
        final fifteenMinBefore = event.startTime.subtract(const Duration(minutes: 15));
        final fiveMinBefore = event.startTime.subtract(const Duration(minutes: 5));

        if (fifteenMinBefore.isAfter(DateTime.now())) {
          await _notificationService.scheduleCalendarEventReminder(
            event,
            fifteenMinBefore,
            15,
          );
        }

        if (fiveMinBefore.isAfter(DateTime.now())) {
          await _notificationService.scheduleCalendarEventReminder(
            event,
            fiveMinBefore,
            5,
          );
        }
      }
    }
  }

  void startAutoSync({Duration interval = const Duration(minutes: 15)}) {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(interval, (_) async {
      await syncAllCalendars();
    });
  }

  void stopAutoSync() {
    _syncTimer?.cancel();
    _syncTimer = null;
  }

  List<CalendarAccount> get connectedAccounts => List.unmodifiable(_connectedAccounts);
  
  List<CalendarEvent> get cachedEvents => List.unmodifiable(_cachedEvents);
  
  DateTime? get lastSyncTime => _lastSyncTime;

  bool isProviderConnected(CalendarProvider provider) {
    return _connectedAccounts.any((a) => a.provider == provider && a.isConnected);
  }

  Future<List<CalendarEvent>> getEventsForDate(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _cachedEvents.where((event) {
      return event.startTime.isAfter(startOfDay) &&
             event.startTime.isBefore(endOfDay);
    }).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  Future<List<CalendarEvent>> getUpcomingEvents({int days = 7}) async {
    final now = DateTime.now();
    final endDate = now.add(Duration(days: days));

    return _cachedEvents.where((event) {
      return event.startTime.isAfter(now) &&
             event.startTime.isBefore(endDate);
    }).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  Future<List<Map<String, dynamic>>> findConflicts(List<DateTime> proposedTimes) async {
    final conflicts = <Map<String, dynamic>>[];

    for (final proposedTime in proposedTimes) {
      for (final event in _cachedEvents) {
        if (proposedTime.isAfter(event.startTime.subtract(const Duration(hours: 1))) &&
            proposedTime.isBefore(event.endTime.add(const Duration(hours: 1)))) {
          conflicts.add({
            'proposedTime': proposedTime,
            'conflictingEvent': event,
          });
        }
      }
    }

    return conflicts;
  }

  void dispose() {
    stopAutoSync();
  }
}
