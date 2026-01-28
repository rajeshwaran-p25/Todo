# Calendar Integration - Quick Start Guide

## 🚀 What's New

Your Todo app now includes powerful calendar integration features:

### ✨ Features
- **Multi-Provider Sync**: Connect Google Calendar and Outlook Calendar
- **Auto-Sync**: Background sync every 15 minutes keeps events up-to-date
- **Smart Notifications**: Get notified 15 minutes AND 5 minutes before each event
- **Conflict Detection**: Automatically detect scheduling conflicts
- **Beautiful UI**: Modern calendar view with event details

## 📱 Quick Setup (5 minutes)

### Step 1: Install Dependencies
```bash
flutter pub get
```

### Step 2: Configure Google Calendar (Optional)

**Important**: You need to set up Google Cloud credentials to use Google Calendar sync.

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a project and enable Google Calendar API
3. Create OAuth 2.0 credentials for your platform (Android/iOS)
4. Get your SHA-1 fingerprint (Android):
   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
   ```

See `CALENDAR_SETUP.md` for detailed instructions.

### Step 3: Configure Outlook Calendar (Optional)

1. Register app in [Azure Portal](https://portal.azure.com/)
2. Get your Client ID
3. Update `lib/services/outlook_calendar_service.dart`:
   ```dart
   static const String _clientId = 'YOUR_CLIENT_ID';
   static const String _redirectUri = 'YOUR_REDIRECT_URI';
   ```

See `CALENDAR_SETUP.md` for detailed instructions.

### Step 4: Run the App
```bash
flutter run
```

## 🎯 How to Use

### Connect Your Calendar

1. **Open Settings** → Tap the settings icon in the app
2. **Navigate to Calendar Integration** → Find the calendar section
3. **Connect Provider** → Tap "Connect" on Google or Outlook
4. **Authenticate** → Sign in with your account
5. **Grant Permissions** → Allow calendar access

### View Your Events

1. **Calendar Tab** → Navigate to the calendar view
2. **Browse Events** → Swipe through days to see your schedule
3. **Event Details** → Tap any event for full information
4. **Color Coding**:
   - 🔵 Blue = Google Calendar
   - 🟠 Orange = Outlook Calendar

### Manage Notifications

Notifications are **automatically enabled** for all synced events:
- 📅 **15 minutes before** - First reminder
- 📅 **5 minutes before** - Final reminder

**To customize notifications:**
1. Go to Settings → Calendar Integration
2. View notification settings
3. Notifications are managed per event

### Manual Sync

While auto-sync runs every 15 minutes, you can sync manually:
1. Go to Calendar Settings
2. Tap **"Sync Now"**
3. Wait for confirmation

## 🔧 Troubleshooting

### "Failed to connect" Error
- ✅ Check internet connection
- ✅ Verify API credentials are correct
- ✅ Ensure OAuth consent screen is configured
- ✅ Add your email as a test user

### No Notifications
- ✅ Enable notifications in device settings
- ✅ Check app has notification permissions
- ✅ Verify events are in the future
- ✅ Restart the app

### Events Not Syncing
- ✅ Check calendar account is still connected
- ✅ Verify internet connection
- ✅ Try disconnecting and reconnecting
- ✅ Check last sync time in settings

### Google Sign-In Issues
- ✅ Verify SHA-1 fingerprint matches
- ✅ Check package name is correct
- ✅ Enable Google Calendar API
- ✅ Add test users in OAuth consent

## 📋 Testing Without Setup

The app includes **mock calendar data** for testing:
- You can explore the UI without connecting real calendars
- Mock events will appear in the calendar view
- All features work with mock data

To test with mock data:
1. Run the app without configuring OAuth
2. Navigate to Calendar Integration
3. View the mock events and UI

## 🔐 Security Best Practices

- ⚠️ Never commit API keys or secrets to Git
- ✅ Use environment variables for sensitive data
- ✅ Regularly review connected apps in Google/Microsoft accounts
- ✅ Revoke access if you stop using the app

## 📚 File Structure

```
lib/
├── models/
│   └── calendar_event.dart          # Calendar event & account models
├── services/
│   ├── google_calendar_service.dart # Google Calendar API integration
│   ├── outlook_calendar_service.dart # Outlook Calendar API integration
│   ├── calendar_sync_service.dart   # Unified sync service
│   ├── background_sync_service.dart # Background sync worker
│   └── notification_service.dart    # Enhanced with dual reminders
└── widgets/
    ├── calendar_provider_settings.dart # Settings UI
    └── enhanced_calendar_view.dart     # Calendar view UI
```

## 🎨 UI Components

### Calendar Provider Settings
Access via: Settings → Calendar Integration
- Connect/disconnect providers
- View sync status
- Manual sync button
- Connected accounts list

### Enhanced Calendar View
Access via: Calendar Tab
- Week view navigation
- Daily event list
- Event details modal
- Provider color coding

## 🔄 Background Sync

The app uses WorkManager for reliable background sync:
- **Frequency**: Every 15 minutes
- **Conditions**: Requires network connection
- **Battery**: Optimized for minimal battery usage
- **Reliability**: Survives app restarts

## 📞 Support

For detailed setup instructions, see `CALENDAR_SETUP.md`

For issues:
1. Check this quick start guide
2. Review `CALENDAR_SETUP.md` troubleshooting section
3. Verify all dependencies are installed
4. Check app logs for error messages

## 🚀 Next Steps

1. **Connect Your Calendars** - Start with Google or Outlook
2. **Test Notifications** - Create a test event 20 minutes from now
3. **Explore Features** - Try conflict detection and optimal time suggestions
4. **Customize** - Adjust sync frequency and notification preferences

---

**Note**: Full calendar integration requires OAuth setup. See `CALENDAR_SETUP.md` for complete instructions.
