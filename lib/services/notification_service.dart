import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'dart:io' show Platform;
import '../models/todo.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    if (Platform.isWindows) {
      _initialized = true;
      return;
    }

    // Initialize settings for different platforms
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    final InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
      macOS: iosSettings,
      linux: LinuxInitializationSettings(
        defaultActionName: 'Open Todo App',
      ),
    );

    await _flutterLocalNotificationsPlugin.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
      onDidReceiveBackgroundNotificationResponse: _onNotificationTapped,
    );

    _initialized = true;
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap - could navigate to specific todo
    print('Notification tapped: ${response.payload}');
  }

  Future<bool> requestPermissions() async {
    if (Platform.isIOS || Platform.isMacOS) {
      final result = await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
      return result ?? false;
    } else if (Platform.isAndroid) {
      final result = await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      return result ?? false;
    } else if (Platform.isLinux) {
      // Linux doesn't require explicit permission requests
      return true;
    }
    return true; // Windows doesn't require explicit permission
  }

  Future<void> showTodoReminder(Todo todo) async {
    if (Platform.isWindows) return;
    if (!_initialized) await initialize();

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'todo_reminders',
      'Todo Reminders',
      channelDescription: 'Reminders for pending todos',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const LinuxNotificationDetails linuxDetails = LinuxNotificationDetails(
      urgency: LinuxNotificationUrgency.normal,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      macOS: iosDetails,
      linux: linuxDetails,
    );

    await _flutterLocalNotificationsPlugin.show(
      todo.id.hashCode, // Use hashCode as notification ID
      'Todo Reminder',
      todo.title,
      details,
      payload: todo.id, // Store todo ID for navigation
    );
  }

  Future<void> cancelTodoReminder(String todoId) async {
    if (Platform.isWindows) return;
    await _flutterLocalNotificationsPlugin.cancel(todoId.hashCode);
  }

  Future<void> cancelAllReminders() async {
    if (Platform.isWindows) return;
    await _flutterLocalNotificationsPlugin.cancelAll();
  }

  // Schedule a reminder at a specific time (for future use)
  Future<void> scheduleTodoReminder(Todo todo, DateTime scheduledTime) async {
    if (Platform.isWindows) return;
    if (!_initialized) await initialize();

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'scheduled_reminders',
      'Scheduled Todo Reminders',
      channelDescription: 'Scheduled reminders for todos',
      importance: Importance.high,
      priority: Priority.high,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      macOS: iosDetails,
    );

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      todo.id.hashCode,
      'Scheduled Todo Reminder',
      todo.title,
      tz.TZDateTime.from(scheduledTime, tz.local),
      details,
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: todo.id,
    );
  }

  Future<void> scheduleCalendarEventReminder(
    dynamic event,
    DateTime scheduledTime,
    int minutesBefore,
  ) async {
    if (Platform.isWindows) return;
    if (!_initialized) await initialize();

    final String title = event.title ?? 'Calendar Event';
    final String eventId = event.id ?? '';

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'calendar_reminders',
      'Calendar Event Reminders',
      channelDescription: 'Reminders for upcoming calendar events',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
      sound: RawResourceAndroidNotificationSound('notification_sound'),
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'notification_sound.aiff',
    );

    const LinuxNotificationDetails linuxDetails = LinuxNotificationDetails(
      urgency: LinuxNotificationUrgency.critical,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      macOS: iosDetails,
      linux: linuxDetails,
    );

    final notificationId = '${eventId}_$minutesBefore'.hashCode;
    final notificationTitle = minutesBefore == 15 
        ? '📅 Event in 15 minutes' 
        : '📅 Event in 5 minutes';
    final notificationBody = '$title starts soon';

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      notificationId,
      notificationTitle,
      notificationBody,
      tz.TZDateTime.from(scheduledTime, tz.local),
      details,
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: eventId,
    );
  }

  Future<void> cancelCalendarEventReminders(String eventId) async {
    await _flutterLocalNotificationsPlugin.cancel('${eventId}_15'.hashCode);
    await _flutterLocalNotificationsPlugin.cancel('${eventId}_5'.hashCode);
  }

  Future<void> scheduleDualReminders({
    required String id,
    required String title,
    required DateTime eventTime,
  }) async {
    if (!_initialized) await initialize();

    final fifteenMinBefore = eventTime.subtract(const Duration(minutes: 15));
    final fiveMinBefore = eventTime.subtract(const Duration(minutes: 5));

    if (fifteenMinBefore.isAfter(DateTime.now())) {
      await scheduleCalendarEventReminder(
        {'id': id, 'title': title},
        fifteenMinBefore,
        15,
      );
    }

    if (fiveMinBefore.isAfter(DateTime.now())) {
      await scheduleCalendarEventReminder(
        {'id': id, 'title': title},
        fiveMinBefore,
        5,
      );
    }
  }
}
