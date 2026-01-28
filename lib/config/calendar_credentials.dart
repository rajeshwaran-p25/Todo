// Google Calendar OAuth Credentials
// Replace these with your actual credentials from Google Cloud Console

class CalendarCredentials {
  // Get this from Google Cloud Console > Credentials > OAuth 2.0 Client IDs
  // Application type: Desktop app
  static const String googleClientId = '';
  static const String googleClientSecret = '';
  
  // Outlook/Microsoft credentials
  // Get these from Azure Portal > App registrations
  static const String outlookClientId = 'YOUR_OUTLOOK_CLIENT_ID';
  static const String outlookRedirectUri = 'http://localhost:8080/auth/callback';
}
