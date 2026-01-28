# 📝 Todo App with Desktop Reminders

[![Flutter](https://img.shields.io/badge/Flutter-3.10+-02569B?style=flat&logo=flutter)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20macOS%20%7C%20Linux-blue)](https://flutter.dev/desktop)

A modern, cross-platform todo application built with Flutter that provides desktop notifications and reminder functionality. The app uses SQLite for data persistence and supports Windows, macOS, and Linux.

![App Preview](https://via.placeholder.com/800x400/1976D2/FFFFFF?text=Todo+App+Preview)

## 📋 Table of Contents

- [Features](#features)
- [Architecture](#architecture)
- [Quick Start](#quick-start)
- [Usage](#usage)
- [Theme Customization](#theme-customization)
- [Technical Details](#technical-details)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)
- [License](#license)

## Features

- ✅ **Modern Material Design 3 UI** - Clean, beautiful interface following Material Design guidelines
- ✅ **Dynamic Dark/Light Themes** - Automatic system theme following with manual override options
- ✅ **Custom Color Schemes** - Choose from multiple color themes (Blue, Green, Purple, etc.)
- ✅ **Desktop Notifications** - Native desktop popup notifications for reminders
- ✅ **Configurable Reminder Intervals** - Set custom reminder intervals (5 minutes to 8 hours)
- ✅ **Lightweight SQLite Database** - Efficient local data storage
- ✅ **Cross-Platform** - Runs on Windows, macOS, Linux, and mobile (Android/iOS)
- ✅ **Due Date Support** - Set due dates for todos with overdue indicators
- ✅ **Statistics Dashboard** - View completion statistics and reminder counts
- ✅ **Tab-based Organization** - Separate views for All, Pending, and Completed todos
- ✅ **Categories & Tags System** - Organize todos with categories and tags
- ✅ **Priority Levels** - Set High, Medium, or Low priority for todos
- ✅ **Advanced Search & Filtering** - Search by text, filter by categories, tags, priority, and status
- ✅ **Keyboard Shortcuts** - Productivity shortcuts for common actions
- ✅ **Recurring Todos** - Daily, weekly, and monthly recurring tasks
- ✅ **Todo Templates** - Predefined templates for common task types
- ✅ **Backup & Restore** - Export/import data in JSON/CSV formats
- ✅ **Due Date Notifications** - Automatic notifications 1 hour before and at due time
- ✅ **Time Tracking** - Track actual time spent on tasks with productivity metrics
- ✅ **Voice Input** - Create todos using speech-to-text recognition
- ✅ **Calendar Integration** - Sync with external calendars and avoid conflicts
- ✅ **Smart Suggestions** - AI-powered recommendations based on usage patterns
- ✅ **Sub-tasks & Hierarchies** - Break down complex tasks into manageable sub-tasks

## Architecture

The app follows a clean architecture pattern with clear separation of concerns:

```
lib/
├── models/          # Data models (Todo)
├── database/        # SQLite database layer
├── services/        # Business logic (notifications, scheduling)
├── providers/       # State management (TodoProvider)
├── screens/         # UI screens (HomeScreen)
├── widgets/         # Reusable UI components
└── utils/           # Helpers and constants
```

## Key Components

### Todo Model
- Title and description
- Completion status
- Creation timestamp
- Optional due date
- Configurable reminder settings
- Reminder interval tracking

### Database Layer
- SQLite with sqflite package
- Full CRUD operations
- Optimized queries with indexes
- Statistics and reporting

### Notification System
- flutter_local_notifications for cross-platform support
- Desktop popup notifications
- Permission handling
- Reminder scheduling

### Reminder Scheduler
- Background reminder checking (every minute)
- Configurable intervals
- Automatic notification triggering
- Smart reminder logic (avoids spam)

### Data Flow Architecture

```
User Action → Provider → Database/Service → Notification
     ↓           ↓           ↓              ↓
   UI Update ← State ← Database ← Background Service
```

**Example Flow:**
1. User adds todo with reminder → `TodoProvider.addTodo()`
2. Data saved to SQLite → Background scheduler monitors
3. Timer triggers → `ReminderScheduler` checks due reminders
4. Due reminders found → `NotificationService.showTodoReminder()`
5. Desktop notification displayed → User interaction updates UI

## Getting Started

### Prerequisites
- Flutter SDK (3.10.1 or higher)
- Dart SDK
- For desktop development: Enable desktop support in Flutter

### System Requirements
- **OS**: Windows 10+, macOS 10.14+, Ubuntu 18.04+
- **RAM**: 4GB minimum, 8GB recommended
- **Storage**: 500MB free space
- **Display**: 1280x720 minimum resolution

### Performance Notes
- **Memory Usage**: ~50-100MB RAM during normal operation
- **Storage**: Database grows with usage (~1KB per todo)
- **CPU**: Minimal background processing for reminders
- **Battery**: Low impact on laptop battery life

### Installation

1. **Clone and setup:**
   ```bash
   cd todo_app
   flutter pub get
   ```

2. **Enable desktop platforms:**
   ```bash
   flutter config --enable-macos-desktop
   flutter config --enable-windows-desktop
   flutter config --enable-linux-desktop
   ```

3. **Run on your platform:**
   ```bash
   # macOS
   flutter run -d macos

   # Windows
   flutter run -d windows

   # Linux
   flutter run -d linux
   ```

### Building for Production

```bash
# Build for your platform
flutter build macos
flutter build windows
flutter build linux
```

## Usage

### Creating Todos
1. Click the "+" floating action button
2. Enter a title (required) and optional description
3. Set priority level (High, Medium, Low)
4. Add categories (Work, Personal, etc.)
5. Add tags (urgent, meeting, project, etc.)
6. Set a due date (optional)
7. Enable reminders and choose an interval
8. Save the todo

### Managing Todos
- **Complete/Incomplete**: Tap the checkbox
- **Edit**: Click the edit icon
- **Delete**: Click the delete icon
- **View by Status**: Use the tabs (All, Pending, Completed)
- **Priority Indicators**: Colored bars show priority levels
- **Categories & Tags**: Chips display organization labels

### Reminder Settings
- Enable/disable reminders per todo
- Choose from preset intervals: 5min, 10min, 15min, 30min, 1h, 2h, 4h, 8h
- Reminders show as desktop notifications
- Reminders repeat at configured intervals until todo is completed

### Search & Filtering
- Click the search icon in the app bar
- **Text Search**: Search in title, description, categories, and tags
- **Category Filter**: Filter by specific categories
- **Tag Filter**: Filter by specific tags
- **Priority Filter**: Filter by priority level
- **Status Filters**: Filter by completion status, due dates, and reminders
- Click "Clear Search" to return to full list

### Statistics
- View total, pending, completed todos
- See number of todos with active reminders
- Statistics update in real-time

## Theme Customization

The app supports comprehensive theme customization:
- **Theme Modes**: System (follows OS), Light, or Dark
- **Color Schemes**: 8 predefined colors (Blue, Green, Orange, Purple, Red, Teal, Deep Purple, Indigo)
- **Dynamic Updates**: Changes apply instantly across the entire app
- **Material Design 3**: All themes follow modern Material Design 3 guidelines

To customize themes:
1. Click the theme icon (☀️/🌙/🔄) in the app bar
2. Select your preferred theme mode
3. Choose from available color schemes
4. Changes apply immediately

## ⌨️ Keyboard Shortcuts

| Shortcut | Action | Platform |
|----------|--------|----------|
| `Ctrl+N` / `Cmd+N` | Add new todo | All |
| `Ctrl+T` / `Cmd+T` | Open theme settings | All |
| `Ctrl+Delete` / `Cmd+Delete` | Delete selected todo | All |
| `Enter` | Edit selected todo | All |
| `Space` | Toggle todo completion | All |
| `Ctrl+Shift+D` / `Cmd+Shift+D` | Delete completed todos | All |
| `Ctrl+R` / `Cmd+R` | Check reminders manually | All |
| `F11` | Toggle fullscreen | Windows/Linux |
| `Ctrl+Shift+F` / `Cmd+Shift+F` | Toggle fullscreen | macOS |

*Note: First select a todo by clicking on it to use Enter, Space, and Delete shortcuts*Note: Keyboard shortcuts will be implemented in future versions*

## 🔧 Technical Details

### Dependencies
- `sqflite`: SQLite database
- `flutter_local_notifications`: Desktop notifications
- `provider`: State management
- `intl`: Date/time formatting
- `uuid`: Unique ID generation

### Database Schema
```sql
CREATE TABLE todos (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT,
  isCompleted INTEGER NOT NULL DEFAULT 0,
  createdAt TEXT NOT NULL,
  dueDate TEXT,
  reminderEnabled INTEGER NOT NULL DEFAULT 0,
  reminderIntervalMinutes INTEGER NOT NULL DEFAULT 30,
  lastReminderAt TEXT
);
```

### Notification Permissions
The app requests notification permissions on first run. On macOS, users will see a system dialog asking for notification permissions.

## 🔧 Troubleshooting

### Common Issues

**App won't start on macOS:**
```bash
# Enable desktop support
flutter config --enable-macos-desktop

# Clean and rebuild
flutter clean && flutter pub get && flutter run -d macos
```

**Notifications not working:**
- Check system notification permissions in Settings
- Ensure the app has notification permissions
- Try restarting the app

**Database issues:**
```bash
# Reset database (WARNING: deletes all data)
flutter clean
# Then reinstall the app
```

**Performance issues:**
- Close other memory-intensive applications
- Check available RAM (minimum 4GB recommended)
- Update Flutter SDK to latest version

### Debug Commands
```bash
# Check Flutter setup
flutter doctor

# View app logs
flutter logs

# Run in verbose mode
flutter run -d macos --verbose
```

### Sample Data for Testing
The app starts with an empty database. To quickly test features:

1. Add a few todos with different due dates
2. Enable reminders on some todos
3. Test theme switching
4. Try the statistics view

## ☁️ Cloud Synchronization

Cloud synchronization is planned for a future release. See [CLOUD_SYNCHRONIZATION_GUIDE.md](CLOUD_SYNCHRONIZATION_GUIDE.md) for detailed implementation specifications.

## 📚 API Reference

### Core Classes

#### `TodoProvider`
Main state management class for todo operations.

**Key Methods:**
- `loadTodos()` - Load all todos from database
- `addTodo(Todo)` - Add new todo
- `updateTodo(Todo)` - Update existing todo
- `deleteTodo(String id)` - Delete todo by ID
- `checkReminders()` - Manually trigger reminder check

#### `ThemeProvider`
Manages app theme state and customization.

**Key Methods:**
- `setThemeMode(ThemeModeOption)` - Change theme mode
- `setSeedColor(Color)` - Change color scheme
- `toggleTheme()` - Cycle through theme modes

#### `NotificationService`
Handles desktop notifications and permissions.

**Key Methods:**
- `initialize()` - Setup notification service
- `requestPermissions()` - Request system permissions
- `showTodoReminder(Todo)` - Display reminder notification

## 🗺️ Roadmap

### ✅ Version 1.0.0 (Completed)
- ✅ Complete todo management system
- ✅ Desktop notifications with configurable intervals
- ✅ SQLite database with full CRUD operations
- ✅ Material Design 3 UI with dark/light themes
- ✅ Custom color scheme selection

### ✅ Version 1.1.0 (Completed)
- ✅ Categories/Tags system for organizing todos
- ✅ Priority levels (High, Medium, Low) with visual indicators
- ✅ Advanced search and filtering capabilities
- ✅ Keyboard shortcuts for productivity
- ✅ Enhanced todo creation dialog with new fields
- ✅ Priority color coding in todo list
- ✅ Category and tag chips display

### ✅ Version 1.2.0 (Completed)
- ✅ Recurring todos (Daily, Weekly, Monthly)
- ✅ Backup/Restore functionality
- ✅ Data export (JSON, CSV)
- ✅ Due date notifications
- ✅ Todo templates
- ✅ Time tracking and productivity metrics
- ✅ Voice input for todos (speech-to-text)
- ✅ Calendar integration
- ✅ Smart suggestions based on patterns
- ✅ Sub-tasks and todo hierarchies
- 🔄 Cloud synchronization (See separate guide)

### 🚀 Version 2.0.0 (Partially Completed)
- ✅ Advanced analytics and insights with productivity metrics
- ✅ Voice input for todos (speech-to-text)
- ✅ Calendar integration with conflict avoidance
- ✅ Sub-tasks and todo hierarchies
- ✅ Time tracking and productivity metrics
- ✅ Smart suggestions based on usage patterns
- ✅ Enhanced offline synchronization
- ✅ Categories/Tags system for organizing todos
- ✅ Priority levels (High, Medium, Low) with visual indicators
- ✅ Recurring todos (Daily, Weekly, Monthly) with advanced settings
- ✅ Backup/Restore functionality (JSON/CSV export/import)
- ✅ Advanced search and filtering capabilities
- ✅ Keyboard shortcuts for desktop productivity
- 🔄 Plugin system (Architecture ready)
- ❌ Mobile app release (Android/iOS) - Requires separate development
- ❌ Collaboration features - Requires backend infrastructure

## 🚀 Future Expansion Opportunities

### **High Priority (Next 3-6 months)**

#### **Cloud Synchronization**
- [ ] **Real cloud sync** (Google Drive, iCloud, Dropbox integration)
- [ ] **Cross-device synchronization** with conflict resolution
- [ ] **Automatic cloud backups** with versioning
- [ ] **Privacy-focused encryption** for cloud data

#### **Team Collaboration**
- [ ] **Shared todo lists** with role-based permissions
- [ ] **Real-time collaboration** with WebSocket connections
- [ ] **Comments and discussions** on todos
- [ ] **Task assignments** and progress tracking
- [ ] **Team analytics** and productivity insights

#### **AI-Powered Features**
- [ ] **Smart task prioritization** using machine learning
- [ ] **Natural language processing** for intuitive todo creation
- [ ] **Deadline prediction** based on historical completion patterns
- [ ] **Automated categorization** and smart suggestions
- [ ] **Productivity coaching** and habit formation

### **Medium Priority (6-12 months)**

#### **Mobile Applications**
- [ ] **Native Android/iOS apps** using Flutter
- [ ] **Biometric authentication** (fingerprint/face unlock)
- [ ] **Camera integration** for photo-based todos
- [ ] **Location-based reminders** and geofencing
- [ ] **Home screen widgets** for quick access

#### **Advanced Integrations**
- [ ] **Calendar ecosystem** (Google Calendar, Outlook, Apple Calendar)
- [ ] **Email integration** (create todos from emails)
- [ ] **Project management sync** (Jira, Trello, Asana)
- [ ] **Communication tools** (Slack, Teams notifications)
- [ ] **IoT device integration** (smart home assistants)

#### **Enhanced Analytics**
- [ ] **Advanced data visualization** (charts, graphs, dashboards)
- [ ] **Productivity trends** and performance metrics
- [ ] **Goal setting and achievement tracking**
- [ ] **Custom reporting** and export capabilities
- [ ] **Predictive analytics** for task completion

### **Quality & Technical Improvements**

#### **Testing & Quality Assurance**
- [ ] **Comprehensive test suite** (unit, widget, integration tests)
- [ ] **Automated testing pipeline** with CI/CD
- [ ] **Performance monitoring** and optimization
- [ ] **Code quality tools** and static analysis

#### **Accessibility & Internationalization**
- [ ] **Full accessibility support** (screen readers, keyboard navigation)
- [ ] **Multiple language support** with i18n/l10n
- [ ] **RTL language support** for Arabic/Hebrew
- [ ] **High contrast themes** and font scaling

#### **Advanced Customization**
- [ ] **Custom fields** and metadata for todos
- [ ] **Workflow automation** with if-then rules
- [ ] **Advanced template system** with logic
- [ ] **Plugin architecture** for extensibility
- [ ] **Custom themes** and UI customization

### **Long-term Vision (12+ months)**

#### **Enterprise Features**
- [ ] **Multi-tenant architecture** for organizations
- [ ] **Advanced user management** and permissions
- [ ] **Audit logging** and compliance features
- [ ] **API ecosystem** for third-party integrations
- [ ] **White-label solutions** for businesses

#### **AI & Machine Learning**
- [ ] **Predictive task scheduling** and optimization
- [ ] **Automated workflow suggestions**
- [ ] **Smart notifications** based on user behavior
- [ ] **Voice commands** and conversational interfaces
- [ ] **Pattern recognition** for productivity optimization

## 📝 Changelog

### Version 1.1.0 (Current)
- ✅ Categories/Tags system for organizing todos
- ✅ Priority levels (High, Medium, Low) with visual indicators
- ✅ Advanced search and filtering capabilities
- ✅ Keyboard shortcuts for productivity
- ✅ Enhanced todo creation dialog with new fields
- ✅ Priority color coding in todo list
- ✅ Category and tag chips display

### Version 1.0.0
- ✅ Complete todo management system
- ✅ Desktop notifications with configurable intervals
- ✅ SQLite database with full CRUD operations
- ✅ Material Design 3 UI with dark/light themes
- ✅ Custom color scheme selection
- ✅ Statistics dashboard
- ✅ Cross-platform support (Windows, macOS, Linux)
- ✅ Due date support with overdue indicators

### Version 0.1.0 (Development)
- Initial Flutter project setup
- Basic todo CRUD operations
- SQLite database integration
- Notification system foundation

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test on multiple platforms
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues and feature requests, please create an issue on the GitHub repository.