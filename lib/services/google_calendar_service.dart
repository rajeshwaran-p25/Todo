import 'package:googleapis/calendar/v3.dart' as calendar;
import 'package:googleapis_auth/auth_io.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import '../models/calendar_event.dart';

class GoogleCalendarService {
  static final GoogleCalendarService _instance = GoogleCalendarService._internal();
  factory GoogleCalendarService() => _instance;
  GoogleCalendarService._internal();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      calendar.CalendarApi.calendarReadonlyScope,
      calendar.CalendarApi.calendarEventsScope,
    ],
  );

  GoogleSignInAccount? _currentUser;
  calendar.CalendarApi? _calendarApi;

  Future<CalendarAccount?> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) return null;

      _currentUser = account;
      final authHeaders = await account.authHeaders;
      final authenticateClient = GoogleAuthClient(authHeaders);
      _calendarApi = calendar.CalendarApi(authenticateClient);

      return CalendarAccount(
        id: account.id,
        provider: CalendarProvider.google,
        email: account.email,
        displayName: account.displayName ?? account.email,
        isConnected: true,
        lastSyncTime: DateTime.now(),
      );
    } catch (e) {
      print('Error signing in to Google: $e');
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      _currentUser = null;
      _calendarApi = null;
    } catch (e) {
      print('Error signing out from Google: $e');
    }
  }

  Future<bool> isSignedIn() async {
    return await _googleSignIn.isSignedIn();
  }

  Future<List<CalendarEvent>> fetchEvents({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (_calendarApi == null) {
      throw Exception('Not signed in to Google Calendar');
    }

    try {
      final start = startDate ?? DateTime.now();
      final end = endDate ?? DateTime.now().add(const Duration(days: 30));

      final events = await _calendarApi!.events.list(
        'primary',
        timeMin: start.toUtc(),
        timeMax: end.toUtc(),
        singleEvents: true,
        orderBy: 'startTime',
      );

      final calendarEvents = <CalendarEvent>[];

      for (final event in events.items ?? []) {
        if (event.start?.dateTime == null && event.start?.date == null) continue;

        final startTime = event.start?.dateTime?.toLocal() ??
            DateTime.parse(event.start!.date!);
        final endTime = event.end?.dateTime?.toLocal() ??
            DateTime.parse(event.end!.date!);

        calendarEvents.add(CalendarEvent(
          id: event.id ?? '',
          title: event.summary ?? 'Untitled Event',
          description: event.description,
          startTime: startTime,
          endTime: endTime,
          location: event.location,
          provider: CalendarProvider.google,
          providerId: event.id ?? '',
          isAllDay: event.start?.date != null,
          attendees: event.attendees?.map((a) => a.email ?? '').toList() ?? [],
          recurrence: event.recurrence?.join(', '),
        ));
      }

      return calendarEvents;
    } catch (e) {
      print('Error fetching Google Calendar events: $e');
      return [];
    }
  }

  Future<bool> createEvent(CalendarEvent event) async {
    if (_calendarApi == null) {
      throw Exception('Not signed in to Google Calendar');
    }

    try {
      final calendarEvent = calendar.Event(
        summary: event.title,
        description: event.description,
        location: event.location,
        start: calendar.EventDateTime(
          dateTime: event.startTime.toUtc(),
          timeZone: 'UTC',
        ),
        end: calendar.EventDateTime(
          dateTime: event.endTime.toUtc(),
          timeZone: 'UTC',
        ),
        attendees: event.attendees
            .map((email) => calendar.EventAttendee(email: email))
            .toList(),
      );

      await _calendarApi!.events.insert(calendarEvent, 'primary');
      return true;
    } catch (e) {
      print('Error creating Google Calendar event: $e');
      return false;
    }
  }

  Future<bool> updateEvent(CalendarEvent event) async {
    if (_calendarApi == null) {
      throw Exception('Not signed in to Google Calendar');
    }

    try {
      final calendarEvent = calendar.Event(
        summary: event.title,
        description: event.description,
        location: event.location,
        start: calendar.EventDateTime(
          dateTime: event.startTime.toUtc(),
          timeZone: 'UTC',
        ),
        end: calendar.EventDateTime(
          dateTime: event.endTime.toUtc(),
          timeZone: 'UTC',
        ),
      );

      await _calendarApi!.events.update(
        calendarEvent,
        'primary',
        event.providerId,
      );
      return true;
    } catch (e) {
      print('Error updating Google Calendar event: $e');
      return false;
    }
  }

  Future<bool> deleteEvent(String eventId) async {
    if (_calendarApi == null) {
      throw Exception('Not signed in to Google Calendar');
    }

    try {
      await _calendarApi!.events.delete('primary', eventId);
      return true;
    } catch (e) {
      print('Error deleting Google Calendar event: $e');
      return false;
    }
  }
}

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}
