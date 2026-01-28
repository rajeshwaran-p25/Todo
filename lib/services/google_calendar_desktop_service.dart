import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:googleapis/calendar/v3.dart' as calendar;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/calendar_event.dart';
import '../config/calendar_credentials.dart';

class GoogleCalendarDesktopService {
  static final GoogleCalendarDesktopService _instance = GoogleCalendarDesktopService._internal();
  factory GoogleCalendarDesktopService() => _instance;
  GoogleCalendarDesktopService._internal();

  String? _accessToken;
  String? _refreshToken;
  DateTime? _tokenExpiry;
  calendar.CalendarApi? _calendarApi;
  HttpServer? _redirectServer;
  
  static const String _legacyAccessTokenKey = 'google_access_token';
  static const String _legacyRefreshTokenKey = 'google_refresh_token';
  static const String _legacyTokenExpiryKey = 'google_token_expiry';
  static const String _legacyUserEmailKey = 'google_user_email';
  static const String _legacyUserNameKey = 'google_user_name';
  static const String _legacyUserIdKey = 'google_user_id';

  static const String _accountsKey = 'google_calendar_accounts_v1';

  static const String _authEndpoint = 'https://accounts.google.com/o/oauth2/v2/auth';
  static const String _tokenEndpoint = 'https://oauth2.googleapis.com/token';
  static const String _redirectUrl = 'http://localhost:8888/auth';
  static const List<String> _scopes = [
    'openid',
    'email',
    'profile',
    'https://www.googleapis.com/auth/calendar.readonly',
    'https://www.googleapis.com/auth/calendar.events',
  ];

  Future<List<CalendarAccount>> _loadStoredAccountsRaw() async {
    final prefs = await SharedPreferences.getInstance();
    final accountsJson = prefs.getString(_accountsKey);
    if (accountsJson == null) return [];

    final decoded = json.decode(accountsJson);
    if (decoded is! List) return [];

    return decoded
        .whereType<Map<String, dynamic>>()
        .map((j) => CalendarAccount.fromJson(j))
        .toList();
  }

  Future<List<CalendarAccount>> restoreSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final accountsJson = prefs.getString(_accountsKey);
      if (accountsJson != null) {
        final decoded = json.decode(accountsJson);
        if (decoded is List) {
          final accounts = decoded
              .whereType<Map<String, dynamic>>()
              .map((j) => CalendarAccount.fromJson(j))
              .toList();
          final connected = accounts.where((a) => a.isConnected).toList();
          if (connected.isNotEmpty) {
            final first = connected.first;
            _accessToken = first.accessToken;
            _refreshToken = first.refreshToken;
            _tokenExpiry = first.tokenExpiryTime;
            await _ensureValidToken();
            if (_accessToken != null) {
              _calendarApi = calendar.CalendarApi(_AuthenticatedClient(_accessToken!));

              final userInfo = await _getUserInfo();
              final email = userInfo['email'] as String?;
              final name = userInfo['name'] as String?;
              if (email != null || name != null) {
                final updated = first.copyWith(
                  email: email ?? first.email,
                  displayName: name ?? first.displayName,
                );
                await _upsertStoredAccount(updated);
              }
            }
          }
          return accounts;
        }
      }

      _accessToken = prefs.getString(_legacyAccessTokenKey);
      _refreshToken = prefs.getString(_legacyRefreshTokenKey);
      final expiryString = prefs.getString(_legacyTokenExpiryKey);

      if (_accessToken == null || _refreshToken == null) {
        print('No saved tokens found');
        return [];
      }

      if (expiryString != null) {
        _tokenExpiry = DateTime.parse(expiryString);
      }

      await _ensureValidToken();

      if (_accessToken != null) {
        _calendarApi = calendar.CalendarApi(_AuthenticatedClient(_accessToken!));

        final userInfo = await _getUserInfo();
        final userEmail = (userInfo['email'] as String?) ??
            prefs.getString(_legacyUserEmailKey) ??
            'user@gmail.com';
        final userName = (userInfo['name'] as String?) ??
            prefs.getString(_legacyUserNameKey) ??
            'Google User';
        final userId = prefs.getString(_legacyUserIdKey) ?? 'google_user';

        final account = CalendarAccount(
          id: userId,
          provider: CalendarProvider.google,
          email: userEmail,
          displayName: userName,
          isConnected: true,
          lastSyncTime: DateTime.now(),
          accessToken: _accessToken,
          refreshToken: _refreshToken,
          tokenExpiryTime: _tokenExpiry,
        );
        await _upsertStoredAccount(account);

        print('Google Calendar: Session restored for $userEmail');
        return [account];
      }

      return [];
    } catch (e) {
      print('Error restoring Google Calendar session: $e');
      return [];
    }
  }

  Future<CalendarAccount?> restoreSession() async {
    final accounts = await restoreSessions();
    if (accounts.isEmpty) return null;
    return accounts.firstWhere(
      (a) => a.isConnected,
      orElse: () => accounts.first,
    );
  }

  Future<void> _saveTokens(Map<String, dynamic> userInfo) async {
    try {
      final account = CalendarAccount(
        id: (userInfo['id'] ?? 'google_user') as String,
        provider: CalendarProvider.google,
        email: (userInfo['email'] ?? 'user@gmail.com') as String,
        displayName: (userInfo['name'] ?? 'Google User') as String,
        isConnected: true,
        lastSyncTime: DateTime.now(),
        accessToken: _accessToken,
        refreshToken: _refreshToken,
        tokenExpiryTime: _tokenExpiry,
      );

      await _upsertStoredAccount(account);
      print('Google Calendar: Tokens saved to persistent storage');
    } catch (e) {
      print('Error saving tokens: $e');
    }
  }

  Future<void> _upsertStoredAccount(CalendarAccount account) async {
    final prefs = await SharedPreferences.getInstance();
    final accountsJson = prefs.getString(_accountsKey);
    List<dynamic> list = [];
    if (accountsJson != null) {
      final decoded = json.decode(accountsJson);
      if (decoded is List) {
        list = decoded;
      }
    }

    final accounts = list
        .whereType<Map<String, dynamic>>()
        .map((j) => CalendarAccount.fromJson(j))
        .toList();

    final idx = accounts.indexWhere(
      (a) => a.provider == CalendarProvider.google && a.id == account.id,
    );

    if (idx >= 0) {
      accounts[idx] = account;
    } else {
      accounts.add(account);
    }

    await prefs.setString(
      _accountsKey,
      json.encode(accounts.map((a) => a.toJson()).toList()),
    );
  }

  Future<void> _clearTokens() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyAccessTokenKey);
      await prefs.remove(_legacyRefreshTokenKey);
      await prefs.remove(_legacyTokenExpiryKey);
      await prefs.remove(_legacyUserEmailKey);
      await prefs.remove(_legacyUserNameKey);
      await prefs.remove(_legacyUserIdKey);
      await prefs.remove(_accountsKey);
      print('Google Calendar: Tokens cleared from storage');
    } catch (e) {
      print('Error clearing tokens: $e');
    }
  }

  Future<CalendarAccount?> signIn() async {
    try {
      _redirectServer = await HttpServer.bind('localhost', 8888);
      
      final authUrl = Uri.parse(_authEndpoint).replace(queryParameters: {
        'client_id': CalendarCredentials.googleClientId,
        'redirect_uri': _redirectUrl,
        'response_type': 'code',
        'scope': _scopes.join(' '),
        'access_type': 'offline',
        'prompt': 'select_account consent',
      });

      if (await canLaunchUrl(authUrl)) {
        await launchUrl(authUrl, mode: LaunchMode.externalApplication);
      } else {
        print('Could not launch auth URL');
        return null;
      }

      final authCode = await _listenForAuthCode();
      await _redirectServer?.close();
      _redirectServer = null;

      if (authCode == null) {
        print('No auth code received');
        return null;
      }

      final tokenResponse = await http.post(
        Uri.parse(_tokenEndpoint),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'client_id': CalendarCredentials.googleClientId,
          'client_secret': CalendarCredentials.googleClientSecret,
          'code': authCode,
          'redirect_uri': _redirectUrl,
          'grant_type': 'authorization_code',
        },
      );

      if (tokenResponse.statusCode == 200) {
        final tokenData = json.decode(tokenResponse.body);
        _accessToken = tokenData['access_token'];
        _refreshToken = tokenData['refresh_token'];
        _tokenExpiry = DateTime.now().add(
          Duration(seconds: tokenData['expires_in'] ?? 3600),
        );

        _calendarApi = calendar.CalendarApi(_AuthenticatedClient(_accessToken!));

        final userInfo = await _getUserInfo();
        await _saveTokens(userInfo);
        
        return CalendarAccount(
          id: userInfo['id'] ?? 'google_user',
          provider: CalendarProvider.google,
          email: userInfo['email'] ?? 'user@gmail.com',
          displayName: userInfo['name'] ?? 'Google User',
          isConnected: true,
          lastSyncTime: DateTime.now(),
          accessToken: _accessToken,
          refreshToken: _refreshToken,
          tokenExpiryTime: _tokenExpiry,
        );
      } else {
        print('Token exchange failed: ${tokenResponse.body}');
        return null;
      }
    } catch (e) {
      print('Error signing in to Google: $e');
      await _redirectServer?.close();
      _redirectServer = null;
      return null;
    }
  }

  Future<String?> _listenForAuthCode() async {
    try {
      await for (final request in _redirectServer!.take(1)) {
        final uri = request.uri;
        final code = uri.queryParameters['code'];
        
        final htmlResponse = '<!DOCTYPE html><html><head><title>Authentication Successful</title></head><body style="font-family: Arial; text-align: center; padding: 50px;"><h1>Authentication Successful!</h1><p>You can close this window and return to the app.</p><script>window.close();</script></body></html>';
        
        request.response
          ..statusCode = 200
          ..headers.set('Content-Type', 'text/html; charset=utf-8')
          ..write(htmlResponse);
        await request.response.close();
        
        return code;
      }
    } catch (e) {
      print('Error listening for auth code: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>> _getUserInfo() async {
    try {
      final response = await http.get(
        Uri.parse('https://www.googleapis.com/oauth2/v2/userinfo'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      print('Error getting user info: $e');
    }
    return {};
  }

  Future<void> refreshAccessToken() async {
    if (_refreshToken == null) return;

    try {
      final response = await http.post(
        Uri.parse(_tokenEndpoint),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'client_id': CalendarCredentials.googleClientId,
          'client_secret': CalendarCredentials.googleClientSecret,
          'refresh_token': _refreshToken,
          'grant_type': 'refresh_token',
        },
      );

      if (response.statusCode == 200) {
        final tokenData = json.decode(response.body);
        _accessToken = tokenData['access_token'];
        _tokenExpiry = DateTime.now().add(
          Duration(seconds: tokenData['expires_in'] ?? 3600),
        );
        _calendarApi = calendar.CalendarApi(_AuthenticatedClient(_accessToken!));

        if (_accessToken != null && _tokenExpiry != null) {
          final accounts = await _loadStoredAccountsRaw();
          final matching = accounts.where((a) => a.refreshToken == _refreshToken).toList();
          if (matching.isNotEmpty) {
            final updated = matching.first.copyWith(
              accessToken: _accessToken,
              tokenExpiryTime: _tokenExpiry,
              isConnected: true,
            );
            await _upsertStoredAccount(updated);
          }
        }
        print('Google Calendar: Tokens refreshed and saved');
      }
    } catch (e) {
      print('Error refreshing token: $e');
    }
  }

  Future<CalendarAccount> _ensureValidAccountToken(CalendarAccount account) async {
    if (account.tokenExpiryTime != null && DateTime.now().isAfter(account.tokenExpiryTime!)) {
      final refreshed = await _refreshAccessTokenForAccount(account);
      return refreshed ?? account;
    }
    return account;
  }

  Future<CalendarAccount?> _refreshAccessTokenForAccount(CalendarAccount account) async {
    if (account.refreshToken == null) return null;

    try {
      final response = await http.post(
        Uri.parse(_tokenEndpoint),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'client_id': CalendarCredentials.googleClientId,
          'client_secret': CalendarCredentials.googleClientSecret,
          'refresh_token': account.refreshToken,
          'grant_type': 'refresh_token',
        },
      );

      if (response.statusCode == 200) {
        final tokenData = json.decode(response.body);
        final accessToken = tokenData['access_token'] as String?;
        final expiry = DateTime.now().add(
          Duration(seconds: tokenData['expires_in'] ?? 3600),
        );

        if (accessToken == null) return null;

        final updated = account.copyWith(
          accessToken: accessToken,
          tokenExpiryTime: expiry,
          isConnected: true,
        );
        await _upsertStoredAccount(updated);
        return updated;
      }
    } catch (e) {
      print('Error refreshing token: $e');
    }

    return null;
  }

  Future<void> _ensureValidToken() async {
    if (_tokenExpiry != null && DateTime.now().isAfter(_tokenExpiry!)) {
      await refreshAccessToken();
    }
  }

  Future<void> signOut() async {
    await signOutAll();
  }

  Future<void> signOutAll() async {
    await _clearTokens();
    _accessToken = null;
    _refreshToken = null;
    _tokenExpiry = null;
    _calendarApi = null;
    print('Google Calendar: Signed out');
  }

  Future<void> signOutAccount(String accountId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final accountsJson = prefs.getString(_accountsKey);
      if (accountsJson == null) return;
      final decoded = json.decode(accountsJson);
      if (decoded is! List) return;

      final accounts = decoded
          .whereType<Map<String, dynamic>>()
          .map((j) => CalendarAccount.fromJson(j))
          .toList();

      accounts.removeWhere(
        (a) => a.provider == CalendarProvider.google && a.id == accountId,
      );

      await prefs.setString(
        _accountsKey,
        json.encode(accounts.map((a) => a.toJson()).toList()),
      );

      if (_refreshToken != null) {
        final removedWasActive = accounts.every((a) => a.refreshToken != _refreshToken);
        if (removedWasActive) {
          _accessToken = null;
          _refreshToken = null;
          _tokenExpiry = null;
          _calendarApi = null;
        }
      }
    } catch (e) {
      print('Error signing out account: $e');
    }
  }

  bool isSignedIn() {
    return _accessToken != null && 
           _tokenExpiry != null && 
           DateTime.now().isBefore(_tokenExpiry!);
  }

  Future<List<CalendarEvent>> fetchEvents({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final accounts = await restoreSessions();
    final connected = accounts.where((a) => a.isConnected).toList();
    if (connected.isEmpty) {
      throw Exception('Not signed in to Google Calendar');
    }
    return fetchEventsForAccount(
      connected.first,
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<List<CalendarEvent>> fetchEventsForAccount(
    CalendarAccount account, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final active = await _ensureValidAccountToken(account);
      if (active.accessToken == null) {
        throw Exception('Not signed in to Google Calendar');
      }

      final api = calendar.CalendarApi(_AuthenticatedClient(active.accessToken!));
      final start = startDate ?? DateTime.now();
      final end = endDate ?? DateTime.now().add(const Duration(days: 30));

      final events = await api.events.list(
        'primary',
        timeMin: start.toUtc(),
        timeMax: end.toUtc(),
        singleEvents: true,
        orderBy: 'startTime',
        maxResults: 2500,
      );

      print('Google Calendar: Fetched ${events.items?.length ?? 0} events from API');

      final calendarEvents = <CalendarEvent>[];

      for (final event in events.items ?? []) {
        if (event.start?.dateTime == null && event.start?.date == null) {
          print('Skipping event with no start time: ${event.summary}');
          continue;
        }

        final startTime = event.start?.dateTime?.toLocal() ??
            DateTime.parse(event.start!.date!);
        final endTime = event.end?.dateTime?.toLocal() ??
            DateTime.parse(event.end!.date!);

        final calEvent = CalendarEvent(
          id: event.id ?? '',
          title: event.summary ?? 'Untitled Event',
          description: event.description,
          startTime: startTime,
          endTime: endTime,
          location: event.location,
          provider: CalendarProvider.google,
          sourceAccountId: active.id,
          sourceAccountEmail: active.email,
          providerId: event.id ?? '',
          isAllDay: event.start?.date != null,
          attendees: event.attendees?.map((a) => a.email ?? '').whereType<String>().toList() ?? [],
          recurrence: event.recurrence?.join(', '),
        );
        calendarEvents.add(calEvent);
        print('Added event: ${calEvent.title} at ${calEvent.startTime}');
      }

      print('Google Calendar: Returning ${calendarEvents.length} events');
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

    await _ensureValidToken();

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

    await _ensureValidToken();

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

    await _ensureValidToken();

    try {
      await _calendarApi!.events.delete('primary', eventId);
      return true;
    } catch (e) {
      print('Error deleting Google Calendar event: $e');
      return false;
    }
  }
}

class _AuthenticatedClient extends http.BaseClient {
  final String _accessToken;
  final http.Client _client = http.Client();

  _AuthenticatedClient(this._accessToken);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers['Authorization'] = 'Bearer $_accessToken';
    return _client.send(request);
  }
}
