# Calendar Integration Setup Guide

This guide will help you set up Google Calendar and Outlook Calendar integration for your Todo app.

## Features

- ✅ Sync events from Google Calendar and Outlook Calendar
- ✅ Automatic background sync every 15 minutes
- ✅ Dual notifications: 15 minutes and 5 minutes before each event
- ✅ Real-time calendar conflict detection
- ✅ Beautiful calendar view with event details

## Prerequisites

### 1. Google Calendar Setup

#### Step 1: Create a Google Cloud Project
1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select an existing one
3. Enable the Google Calendar API:
   - Navigate to "APIs & Services" > "Library"
   - Search for "Google Calendar API"
   - Click "Enable"

#### Step 2: Configure OAuth Consent Screen
1. Go to "APIs & Services" > "OAuth consent screen"
2. Select "External" user type
3. Click "Create" and fill in the required information:
   - App name: Your Todo App (or TODO)
   - User support email: Your email
   - Developer contact information: Your email
4. Click "Save and Continue"
5. On the **Scopes** page, click "Add or Remove Scopes" and add:
   - `https://www.googleapis.com/auth/calendar.readonly`
   - `https://www.googleapis.com/auth/calendar.events`
   - Or search for "Google Calendar API" and select the calendar scopes
6. Click "Update" then "Save and Continue"
7. On the **Test users** page, add your email addresses
8. Click "Save and Continue" then "Back to Dashboard"

**Note:** If you've already created the OAuth consent screen without scopes, go back to "OAuth consent screen" > "Edit App" > "Scopes" to add them.

#### Step 3: Create OAuth 2.0 Credentials
**Important:** You must complete Step 2 (OAuth Consent Screen with scopes) before creating credentials.
1. Go to "APIs & Services" > "Credentials"
2. Click "Create Credentials" > "OAuth client ID"
3. Select application type based on your platform:

**For Android:**
- Application type: Android
- Package name: `com.yourcompany.todo` (from your AndroidManifest.xml)
- SHA-1 certificate fingerprint: Get it by running:
  ```bash
  keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
  ```

**For iOS:**
- Application type: iOS
- Bundle ID: `com.yourcompany.todo` (from your Info.plist)

**For Windows/Desktop (Recommended for Testing):**
- Application type: **Desktop app**
- Name: TODO (or your app name)
- Click "Create"
- **Download the JSON file** - You'll get a `client_secret_xxx.json` file
- Keep this file safe (don't commit to Git)

**For Web:**
- Application type: Web application
- Authorized redirect URIs: Add your redirect URIs

#### Step 4: Configure Windows App with OAuth Credentials

After creating the Desktop app OAuth client, you'll receive:
- **Client ID**: Something like `123456789-abcdefg.apps.googleusercontent.com`
- **Client Secret**: A secret string

**Option A: Use google_sign_in (Simpler - Recommended)**

The `google_sign_in` package handles OAuth automatically. No manual configuration needed for Windows testing! Just:

1. The credentials are managed by the package
2. When you click "Connect" in the app, a browser window opens
3. Sign in with Google
4. Grant permissions
5. Done!

**Option B: Manual Configuration (Advanced)**

If you need to manually configure credentials, create a file:

`lib/config/google_calendar_config.dart`:
```dart
class GoogleCalendarConfig {
  static const String clientId = 'YOUR_CLIENT_ID_HERE.apps.googleusercontent.com';
  static const String clientSecret = 'YOUR_CLIENT_SECRET_HERE';
}
```

Then update `lib/services/google_calendar_service.dart` to use these credentials.

**Important Security Notes:**
- Never commit credentials to Git
- Add `lib/config/google_calendar_config.dart` to `.gitignore`
- For production, use environment variables or secure storage

#### Step 5: Update Android Configuration (For Mobile Deployment)
Add to `android/app/src/main/AndroidManifest.xml`:
```xml
<manifest>
    <application>
        <!-- Add this inside <application> tag -->
        <meta-data
            android:name="com.google.android.gms.version"
            android:value="@integer/google_play_services_version" />
    </application>
</manifest>
```

#### Step 5: Update iOS Configuration
Add to `ios/Runner/Info.plist`:
```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>com.googleusercontent.apps.YOUR_CLIENT_ID</string>
        </array>
    </dict>
</array>
```

### 2. Outlook Calendar Setup

#### Step 1: Register Your App in Azure
1. Go to [Azure Portal](https://portal.azure.com/)
2. Navigate to "Azure Active Directory" > "App registrations"
3. Click "New registration"
4. Fill in:
   - Name: Your Todo App
   - Supported account types: "Accounts in any organizational directory and personal Microsoft accounts"
   - Redirect URI: 
     - Platform: Mobile and desktop applications
     - URI: `msauth://com.yourcompany.todo/callback` (or your custom scheme)

#### Step 2: Configure API Permissions
1. In your app registration, go to "API permissions"
2. Click "Add a permission" > "Microsoft Graph"
3. Select "Delegated permissions"
4. Add these permissions:
   - `Calendars.ReadWrite`
   - `Calendars.Read`
   - `User.Read`
   - `offline_access`
5. Click "Grant admin consent"

#### Step 3: Get Your Client ID
1. In your app registration, go to "Overview"
2. Copy the "Application (client) ID"
3. Update `lib/services/outlook_calendar_service.dart`:
   ```dart
   static const String _clientId = 'YOUR_CLIENT_ID_HERE';
   static const String _redirectUri = 'msauth://com.yourcompany.todo/callback';
   ```

#### Step 4: Update Android Configuration
Add to `android/app/src/main/AndroidManifest.xml`:
```xml
<activity
    android:name="com.microsoft.identity.client.BrowserTabActivity">
    <intent-filter>
        <action android:name="android.intent.action.VIEW" />
        <category android:name="android.intent.category.DEFAULT" />
        <category android:name="android.intent.category.BROWSABLE" />
        <data
            android:scheme="msauth"
            android:host="com.yourcompany.todo"
            android:path="/callback" />
    </intent-filter>
</activity>
```

## Installation Steps

### 1. Install Dependencies
```bash
flutter pub get
```

### 2. Initialize Timezone Database
Add to your `main.dart` before `runApp()`:
```dart
import 'package:timezone/data/latest.dart' as tz;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  
  // Initialize services
  await NotificationService().initialize();
  await CalendarSyncService().initialize();
  await BackgroundSyncService().initialize();
  
  runApp(const MyApp());
}
```

### 3. Request Permissions

#### Android Permissions
Add to `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
```

#### iOS Permissions
Add to `ios/Runner/Info.plist`:
```xml
<key>NSCalendarsUsageDescription</key>
<string>We need access to your calendar to sync events</string>
<key>NSRemindersUsageDescription</key>
<string>We need access to set reminders for your events</string>
```

## Usage

### Connecting Calendar Accounts

1. Open the app and navigate to Settings
2. Tap on "Calendar Integration"
3. Choose "Connect" for Google Calendar or Outlook Calendar
4. Follow the authentication flow
5. Grant the necessary permissions

### Viewing Calendar Events

1. Navigate to the Calendar tab
2. View your synced events from all connected calendars
3. Tap on any event to see full details
4. Events are color-coded by provider:
   - Blue: Google Calendar
   - Orange: Outlook Calendar

### Notifications

The app will automatically send you notifications:
- **15 minutes before** each event
- **5 minutes before** each event

Make sure notifications are enabled in your device settings.

### Background Sync

The app automatically syncs your calendars every 15 minutes in the background. You can also manually sync by:
1. Going to Calendar Settings
2. Tapping "Sync Now"

## Troubleshooting

### Google Sign-In Issues
- Verify your SHA-1 fingerprint is correct
- Check that the package name matches
- Ensure Google Calendar API is enabled
- Add your email as a test user in OAuth consent screen

### Outlook Sign-In Issues
- Verify your Client ID is correct
- Check redirect URI matches exactly
- Ensure all required permissions are granted
- Check that the app is registered in Azure Portal

### Notifications Not Working
- Check notification permissions in device settings
- Verify timezone initialization in main.dart
- Ensure events are in the future
- Check that background sync is enabled

### Sync Issues
- Check internet connection
- Verify calendar accounts are still connected
- Try disconnecting and reconnecting the account
- Check app permissions in device settings

## Security Notes

- Never commit your Client IDs or secrets to version control
- Use environment variables or secure storage for sensitive data
- Regularly rotate your API credentials
- Review and limit API permissions to only what's needed

## Support

For issues or questions:
1. Check the troubleshooting section above
2. Review the error logs in the app
3. Verify your API credentials are correct
4. Ensure all dependencies are up to date

## Additional Resources

- [Google Calendar API Documentation](https://developers.google.com/calendar)
- [Microsoft Graph Calendar API](https://docs.microsoft.com/en-us/graph/api/resources/calendar)
- [Flutter Local Notifications](https://pub.dev/packages/flutter_local_notifications)
- [WorkManager Plugin](https://pub.dev/packages/workmanager)
