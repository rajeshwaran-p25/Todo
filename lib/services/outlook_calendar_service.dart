import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../models/calendar_event.dart';

class OutlookCalendarService {
  static final OutlookCalendarService _instance = OutlookCalendarService._internal();
  factory OutlookCalendarService() => _instance;
  OutlookCalendarService._internal();

  static const String _clientId = 'YOUR_OUTLOOK_CLIENT_ID';
  static const String _redirectUri = 'YOUR_REDIRECT_URI';
  static const String _authority = 'https://login.microsoftonline.com/common';
  static const String _graphApiEndpoint = 'https://graph.microsoft.com/v1.0';

  String? _accessToken;
  String? _refreshToken;
  DateTime? _tokenExpiry;

  Future<CalendarAccount?> signIn() async {
    try {
      final authUrl = Uri.parse(
        '$_authority/oauth2/v2.0/authorize?'
        'client_id=$_clientId&'
        'response_type=code&'
        'redirect_uri=$_redirectUri&'
        'scope=Calendars.ReadWrite offline_access User.Read&'
        'response_mode=query',
      );

      if (await canLaunchUrl(authUrl)) {
        await launchUrl(authUrl, mode: LaunchMode.externalApplication);
      }

      return null;
    } catch (e) {
      print('Error signing in to Outlook: $e');
      return null;
    }
  }

  Future<void> handleAuthCallback(String code) async {
    try {
      final response = await http.post(
        Uri.parse('$_authority/oauth2/v2.0/token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'client_id': _clientId,
          'code': code,
          'redirect_uri': _redirectUri,
          'grant_type': 'authorization_code',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _accessToken = data['access_token'];
        _refreshToken = data['refresh_token'];
        _tokenExpiry = DateTime.now().add(
          Duration(seconds: data['expires_in']),
        );
      }
    } catch (e) {
      print('Error handling Outlook auth callback: $e');
    }
  }

  Future<void> refreshAccessToken() async {
    if (_refreshToken == null) return;

    try {
      final response = await http.post(
        Uri.parse('$_authority/oauth2/v2.0/token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'client_id': _clientId,
          'refresh_token': _refreshToken,
          'grant_type': 'refresh_token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _accessToken = data['access_token'];
        _tokenExpiry = DateTime.now().add(
          Duration(seconds: data['expires_in']),
        );
      }
    } catch (e) {
      print('Error refreshing Outlook token: $e');
    }
  }

  Future<void> signOut() async {
    _accessToken = null;
    _refreshToken = null;
    _tokenExpiry = null;
  }

  bool isSignedIn() {
    return _accessToken != null && 
           _tokenExpiry != null && 
           DateTime.now().isBefore(_tokenExpiry!);
  }

  Future<void> _ensureValidToken() async {
    if (_tokenExpiry != null && DateTime.now().isAfter(_tokenExpiry!)) {
      await refreshAccessToken();
    }
  }

  Future<List<CalendarEvent>> fetchEvents({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (_accessToken == null) {
      throw Exception('Not signed in to Outlook Calendar');
    }

    await _ensureValidToken();

    try {
      final start = startDate ?? DateTime.now();
      final end = endDate ?? DateTime.now().add(const Duration(days: 30));

      final response = await http.get(
        Uri.parse(
          '$_graphApiEndpoint/me/calendar/calendarView?'
          'startDateTime=${start.toUtc().toIso8601String()}&'
          'endDateTime=${end.toUtc().toIso8601String()}&'
          '\$orderby=start/dateTime',
        ),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final events = data['value'] as List;

        return events.map((event) {
          final startDateTime = event['start']['dateTime'];
          final endDateTime = event['end']['dateTime'];

          return CalendarEvent(
            id: event['id'],
            title: event['subject'] ?? 'Untitled Event',
            description: event['bodyPreview'],
            startTime: DateTime.parse(startDateTime).toLocal(),
            endTime: DateTime.parse(endDateTime).toLocal(),
            location: event['location']?['displayName'],
            provider: CalendarProvider.outlook,
            providerId: event['id'],
            isAllDay: event['isAllDay'] ?? false,
            attendees: (event['attendees'] as List?)
                    ?.map((a) => a['emailAddress']['address'] as String)
                    .toList() ??
                [],
          );
        }).toList();
      }

      return [];
    } catch (e) {
      print('Error fetching Outlook Calendar events: $e');
      return [];
    }
  }

  Future<bool> createEvent(CalendarEvent event) async {
    if (_accessToken == null) {
      throw Exception('Not signed in to Outlook Calendar');
    }

    await _ensureValidToken();

    try {
      final eventData = {
        'subject': event.title,
        'body': {
          'contentType': 'Text',
          'content': event.description ?? '',
        },
        'start': {
          'dateTime': event.startTime.toUtc().toIso8601String(),
          'timeZone': 'UTC',
        },
        'end': {
          'dateTime': event.endTime.toUtc().toIso8601String(),
          'timeZone': 'UTC',
        },
        'location': {
          'displayName': event.location ?? '',
        },
        'attendees': event.attendees
            .map((email) => {
                  'emailAddress': {'address': email},
                  'type': 'required',
                })
            .toList(),
      };

      final response = await http.post(
        Uri.parse('$_graphApiEndpoint/me/calendar/events'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode(eventData),
      );

      return response.statusCode == 201;
    } catch (e) {
      print('Error creating Outlook Calendar event: $e');
      return false;
    }
  }

  Future<bool> updateEvent(CalendarEvent event) async {
    if (_accessToken == null) {
      throw Exception('Not signed in to Outlook Calendar');
    }

    await _ensureValidToken();

    try {
      final eventData = {
        'subject': event.title,
        'body': {
          'contentType': 'Text',
          'content': event.description ?? '',
        },
        'start': {
          'dateTime': event.startTime.toUtc().toIso8601String(),
          'timeZone': 'UTC',
        },
        'end': {
          'dateTime': event.endTime.toUtc().toIso8601String(),
          'timeZone': 'UTC',
        },
      };

      final response = await http.patch(
        Uri.parse('$_graphApiEndpoint/me/calendar/events/${event.providerId}'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode(eventData),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error updating Outlook Calendar event: $e');
      return false;
    }
  }

  Future<bool> deleteEvent(String eventId) async {
    if (_accessToken == null) {
      throw Exception('Not signed in to Outlook Calendar');
    }

    await _ensureValidToken();

    try {
      final response = await http.delete(
        Uri.parse('$_graphApiEndpoint/me/calendar/events/$eventId'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
        },
      );

      return response.statusCode == 204;
    } catch (e) {
      print('Error deleting Outlook Calendar event: $e');
      return false;
    }
  }
}
