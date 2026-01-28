# 📅 How to Configure Calendar via UI - Step by Step Guide

## 🎯 Quick Access (3 Steps)

### **Step 1: Open the App**
Your Todo app should now be running on Windows.

### **Step 2: Click the Tools Menu**
In the top-right corner of the app, click the **🔧 wrench icon** (Tools & Features menu)

### **Step 3: Select "Calendar Integration"**
From the dropdown menu, click **"Calendar Integration"**

---

## 📱 What You'll See

### **Tab 1: Settings**
This is where you configure your calendar connections.

#### **Google Calendar Section**
- **Blue card** with Google Calendar icon
- Shows "Connected" badge if already linked
- **"Connect" button** - Click to sign in with Google
- **"Disconnect" button** - Click to remove connection

#### **Outlook Calendar Section**
- **Orange card** with Outlook Calendar icon
- Shows "Connected" badge if already linked
- **"Connect" button** - Click to sign in with Microsoft
- **"Disconnect" button** - Click to remove connection

#### **Sync Settings**
- Shows last sync time
- **"Sync Now" button** - Manually sync all calendars
- Auto-sync info (15 minutes on mobile, manual on Windows)

#### **Notification Settings**
- ✅ 15 minutes before events
- ✅ 5 minutes before events
- Both are automatically enabled

#### **Connected Accounts List**
- Shows all connected calendar accounts
- Displays email addresses
- Color-coded by provider

### **Tab 2: Calendar View**
Beautiful calendar interface showing all your events.

#### **Features:**
- **Month navigation** - Browse different months
- **Week view** - Swipe through days
- **Event list** - See all events for selected day
- **Color coding:**
  - 🔵 Blue = Google Calendar
  - 🟠 Orange = Outlook Calendar
- **Event details** - Tap any event to see full information

---

## 🔐 First Time Setup

### **Connecting Google Calendar**

1. Click **"Connect"** on Google Calendar card
2. Sign in with your Google account
3. Grant calendar permissions
4. ✅ Done! Events will sync automatically

**Note:** Requires OAuth setup (see `CALENDAR_SETUP.md` for production use)

### **Connecting Outlook Calendar**

1. Click **"Connect"** on Outlook Calendar card
2. Sign in with your Microsoft account
3. Grant calendar permissions
4. ✅ Done! Events will sync automatically

**Note:** Requires Azure app registration (see `CALENDAR_SETUP.md`)

---

## 🔄 Using the Calendar

### **Manual Sync (Windows)**
1. Go to Calendar Settings
2. Click **"Sync Now"** button
3. Wait for confirmation message
4. View updated events in Calendar View tab

### **View Events**
1. Switch to **"Calendar View"** tab
2. Navigate to desired date
3. See all events from all connected calendars
4. Tap event for full details

### **Check Notifications**
- Notifications appear automatically
- 15 minutes before each event
- 5 minutes before each event
- No configuration needed!

---

## 🎨 Visual Guide

```
┌─────────────────────────────────────────┐
│  📱 Todo App                    🔧 ⚙️ 🗑️│  ← Top bar
├─────────────────────────────────────────┤
│  All  │  Pending  │  Completed          │  ← Tabs
├─────────────────────────────────────────┤
│                                         │
│  Click the 🔧 wrench icon above        │
│  ↓                                      │
│  Tools & Features menu opens            │
│  ↓                                      │
│  ✓ Backup & Restore                    │
│  ✓ Templates                           │
│  ✓ Voice Input                         │
│  ✓ Calendar Integration  ← Click this! │
│  ✓ Smart Suggestions                   │
│  ✓ Time Tracking                       │
│  ✓ Analytics                           │
│                                         │
└─────────────────────────────────────────┘
```

---

## 📋 Calendar Settings Screen Layout

```
┌─────────────────────────────────────────┐
│  ← Calendar Integration                 │
├─────────────────────────────────────────┤
│  Settings  │  Calendar View             │  ← Tabs
├─────────────────────────────────────────┤
│                                         │
│  📅 Calendar Providers                  │
│                                         │
│  ┌───────────────────────────────────┐ │
│  │ 📅 Google Calendar                │ │
│  │ Sync events from Google Calendar  │ │
│  │                    [Connect] ──────┼─┼─ Click to connect
│  └───────────────────────────────────┘ │
│                                         │
│  ┌───────────────────────────────────┐ │
│  │ 📅 Outlook Calendar               │ │
│  │ Sync events from Outlook Calendar │ │
│  │                    [Connect] ──────┼─┼─ Click to connect
│  └───────────────────────────────────┘ │
│                                         │
│  ─────────────────────────────────────  │
│                                         │
│  🔄 Sync Settings                       │
│  Last synced: 5 minutes ago             │
│                    [Sync Now] ──────────┼─┼─ Manual sync
│                                         │
│  ─────────────────────────────────────  │
│                                         │
│  🔔 Notification Settings               │
│  ✓ 15 minutes before                   │
│  ✓ 5 minutes before                    │
│                                         │
└─────────────────────────────────────────┘
```

---

## 💡 Tips

### **Testing Without OAuth**
- The UI works without real calendar connections
- You can explore all features
- Mock data is available for testing

### **On Windows**
- Background sync is disabled (WorkManager not supported)
- Use **"Sync Now"** button to refresh events
- All other features work normally

### **On Android/iOS**
- Full background sync every 15 minutes
- Automatic notifications
- All features fully functional

### **Troubleshooting**
- **Can't see the menu?** Look for the 🔧 wrench icon in top-right
- **Connect button doesn't work?** OAuth setup required (see `CALENDAR_SETUP.md`)
- **No events showing?** Click "Sync Now" or connect a calendar
- **App not running?** Run `flutter run -d windows` in terminal

---

## 🚀 Quick Commands

### **Open Calendar Settings:**
1. Click 🔧 (Tools menu)
2. Click "Calendar Integration"

### **Connect Calendar:**
1. Open Calendar Settings
2. Click "Connect" on desired provider
3. Sign in and grant permissions

### **Sync Events:**
1. Open Calendar Settings
2. Click "Sync Now"

### **View Events:**
1. Open Calendar Settings
2. Switch to "Calendar View" tab
3. Navigate to desired date

---

## 📞 Need Help?

- **Setup Guide:** See `CALENDAR_SETUP.md` for OAuth configuration
- **Quick Start:** See `QUICK_START.md` for 5-minute setup
- **Technical Details:** See `IMPLEMENTATION_SUMMARY.md`

---

**🎉 That's it! You now know how to configure calendars via the UI!**
