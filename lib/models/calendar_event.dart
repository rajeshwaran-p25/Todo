class CalendarEvent {
  final String id;
  final String title;
  final String? description;
  final DateTime startTime;
  final DateTime endTime;
  final String? location;
  final CalendarProvider provider;
  final String? sourceAccountId;
  final String? sourceAccountEmail;
  final String providerId;
  final bool isAllDay;
  final List<String> attendees;
  final String? recurrence;

  CalendarEvent({
    required this.id,
    required this.title,
    this.description,
    required this.startTime,
    required this.endTime,
    this.location,
    required this.provider,
    this.sourceAccountId,
    this.sourceAccountEmail,
    required this.providerId,
    this.isAllDay = false,
    this.attendees = const [],
    this.recurrence,
  });

  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    return CalendarEvent(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      location: json['location'] as String?,
      provider: CalendarProvider.values.firstWhere(
        (e) => e.toString() == json['provider'],
        orElse: () => CalendarProvider.local,
      ),
      sourceAccountId: json['sourceAccountId'] as String?,
      sourceAccountEmail: json['sourceAccountEmail'] as String?,
      providerId: json['providerId'] as String,
      isAllDay: json['isAllDay'] as bool? ?? false,
      attendees: (json['attendees'] as List<dynamic>?)?.cast<String>() ?? [],
      recurrence: json['recurrence'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'location': location,
      'provider': provider.toString(),
      'sourceAccountId': sourceAccountId,
      'sourceAccountEmail': sourceAccountEmail,
      'providerId': providerId,
      'isAllDay': isAllDay,
      'attendees': attendees,
      'recurrence': recurrence,
    };
  }

  CalendarEvent copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    String? location,
    CalendarProvider? provider,
    String? sourceAccountId,
    String? sourceAccountEmail,
    String? providerId,
    bool? isAllDay,
    List<String>? attendees,
    String? recurrence,
  }) {
    return CalendarEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      location: location ?? this.location,
      provider: provider ?? this.provider,
      sourceAccountId: sourceAccountId ?? this.sourceAccountId,
      sourceAccountEmail: sourceAccountEmail ?? this.sourceAccountEmail,
      providerId: providerId ?? this.providerId,
      isAllDay: isAllDay ?? this.isAllDay,
      attendees: attendees ?? this.attendees,
      recurrence: recurrence ?? this.recurrence,
    );
  }
}

enum CalendarProvider {
  google,
  outlook,
  local,
}

class CalendarAccount {
  final String id;
  final CalendarProvider provider;
  final String email;
  final String displayName;
  final bool isConnected;
  final DateTime? lastSyncTime;
  final String? accessToken;
  final String? refreshToken;
  final DateTime? tokenExpiryTime;

  CalendarAccount({
    required this.id,
    required this.provider,
    required this.email,
    required this.displayName,
    this.isConnected = false,
    this.lastSyncTime,
    this.accessToken,
    this.refreshToken,
    this.tokenExpiryTime,
  });

  factory CalendarAccount.fromJson(Map<String, dynamic> json) {
    return CalendarAccount(
      id: json['id'] as String,
      provider: CalendarProvider.values.firstWhere(
        (e) => e.toString() == json['provider'],
      ),
      email: json['email'] as String,
      displayName: json['displayName'] as String,
      isConnected: json['isConnected'] as bool? ?? false,
      lastSyncTime: json['lastSyncTime'] != null
          ? DateTime.parse(json['lastSyncTime'] as String)
          : null,
      accessToken: json['accessToken'] as String?,
      refreshToken: json['refreshToken'] as String?,
      tokenExpiryTime: json['tokenExpiryTime'] != null
          ? DateTime.parse(json['tokenExpiryTime'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'provider': provider.toString(),
      'email': email,
      'displayName': displayName,
      'isConnected': isConnected,
      'lastSyncTime': lastSyncTime?.toIso8601String(),
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'tokenExpiryTime': tokenExpiryTime?.toIso8601String(),
    };
  }

  CalendarAccount copyWith({
    String? id,
    CalendarProvider? provider,
    String? email,
    String? displayName,
    bool? isConnected,
    DateTime? lastSyncTime,
    String? accessToken,
    String? refreshToken,
    DateTime? tokenExpiryTime,
  }) {
    return CalendarAccount(
      id: id ?? this.id,
      provider: provider ?? this.provider,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      isConnected: isConnected ?? this.isConnected,
      lastSyncTime: lastSyncTime ?? this.lastSyncTime,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      tokenExpiryTime: tokenExpiryTime ?? this.tokenExpiryTime,
    );
  }

  bool get isTokenExpired {
    if (tokenExpiryTime == null) return true;
    return DateTime.now().isAfter(tokenExpiryTime!);
  }
}
