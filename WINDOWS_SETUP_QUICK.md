# 🖥️ Windows Calendar Setup - Quick Guide

## ✅ You've Already Done:
1. ✅ Created Google Cloud project
2. ✅ Enabled Google Calendar API
3. ✅ Set up OAuth Consent Screen with scopes
4. ✅ Created OAuth 2.0 Client ID (Desktop app)

## 📋 Next Steps:

### **Step 1: Get Your Credentials**

From Google Cloud Console > Credentials page, you should see:

```
OAuth 2.0 Client IDs
Name: TODO (Desktop)
Client ID: 123456789-abc123xyz.apps.googleusercontent.com
```

Click on your client name to view details, you'll see:
- **Client ID**: Copy this
- **Client secret**: Copy this

### **Step 2: Add Credentials to Your App**

1. Open the file: `lib/config/calendar_credentials.dart`

2. Replace the placeholder values:

```dart
class CalendarCredentials {
  // Paste your Client ID here (between the quotes)
  static const String googleClientId = '123456789-abc123xyz.apps.googleusercontent.com';
  
  // Paste your Client Secret here (between the quotes)
  static const String googleClientSecret = 'GOCSPX-abc123xyz';
  
  // Leave Outlook as is for now
  static const String outlookClientId = 'YOUR_OUTLOOK_CLIENT_ID';
  static const String outlookRedirectUri = 'http://localhost:8080/auth/callback';
}
```

### **Step 3: Test the Connection**

1. Save the file
2. Hot reload your app (press `r` in the terminal)
3. In the app:
   - Click 🔧 **Tools menu**
   - Select **"Calendar Integration"**
   - Click **"Connect"** on Google Calendar
   - A browser window should open
   - Sign in with your Google account
   - Grant calendar permissions
   - ✅ Done!

## 🎯 What You'll See:

**Before connecting:**
```
┌─────────────────────────────────┐
│ 📅 Google Calendar              │
│ Sync events from Google Calendar│
│                      [Connect]  │ ← Click here
└─────────────────────────────────┘
```

**After connecting:**
```
┌─────────────────────────────────┐
│ 📅 Google Calendar    ✅Connected│
│ Sync events from Google Calendar│
│                   [Disconnect]  │
└─────────────────────────────────┘
```

## 🔍 Where to Find Your Credentials:

1. Go to: https://console.cloud.google.com/apis/credentials
2. Find your OAuth 2.0 Client ID (should say "Desktop" type)
3. Click on the name
4. You'll see:
   - **Client ID** - Long string ending in `.apps.googleusercontent.com`
   - **Client secret** - Starts with `GOCSPX-`

## 📝 Example (Don't use these - they're fake):

```dart
static const String googleClientId = '882523129434-ntqb7p0l121850qptm0llwr3s6q.apps.googleusercontent.com';
static const String googleClientSecret = 'GOCSPX-3czu_example_secret_xyz';
```

## ⚠️ Important Notes:

1. **Never share your credentials** - Keep them private
2. **Don't commit to Git** - The file is already in `.gitignore`
3. **For testing only** - These credentials are for development
4. **Test users** - Make sure you added your email as a test user in OAuth consent screen

## 🚀 After Setup:

Once connected, your app will:
- ✅ Sync Google Calendar events
- ✅ Show events in the Calendar tab
- ✅ Send notifications 15 min & 5 min before events
- ✅ Combine with Outlook events (if you connect Outlook too)

## 🆘 Troubleshooting:

**"Access blocked" error:**
- Make sure you added your email as a test user in OAuth consent screen
- Check that scopes are added (calendar.readonly and calendar.events)

**"Invalid client" error:**
- Double-check Client ID is copied correctly
- Make sure there are no extra spaces

**Nothing happens when clicking Connect:**
- Check that credentials file is saved
- Try hot restart (press `R` in terminal)

---

**Ready?** Just copy your Client ID and Client Secret into `lib/config/calendar_credentials.dart` and you're good to go! 🎉
