import 'package:flutter/material.dart';
import '../utils/constants.dart';

enum ThemeModeOption { system, light, dark }

class ThemeProvider with ChangeNotifier {
  ThemeModeOption _themeModeOption = ThemeModeOption.system;
  Color _seedColor = AppColors.primary;

  // Available theme colors
  static const List<Color> availableColors = [
    Color(0xFF1976D2), // Blue
    Color(0xFF388E3C), // Green
    Color(0xFFF57C00), // Orange
    Color(0xFF7B1FA2), // Purple
    Color(0xFFD32F2F), // Red
    Color(0xFF00796B), // Teal
    Color(0xFF5E35B1), // Deep Purple
    Color(0xFF303F9F), // Indigo
  ];

  ThemeModeOption get themeModeOption => _themeModeOption;
  Color get seedColor => _seedColor;

  ThemeMode get themeMode {
    switch (_themeModeOption) {
      case ThemeModeOption.light:
        return ThemeMode.light;
      case ThemeModeOption.dark:
        return ThemeMode.dark;
      case ThemeModeOption.system:
        return ThemeMode.system;
    }
  }

  bool get isSystemTheme => _themeModeOption == ThemeModeOption.system;
  bool get isLightTheme => _themeModeOption == ThemeModeOption.light;
  bool get isDarkTheme => _themeModeOption == ThemeModeOption.dark;

  void setThemeMode(ThemeModeOption mode) {
    _themeModeOption = mode;
    notifyListeners();
  }

  void setSeedColor(Color color) {
    _seedColor = color;
    notifyListeners();
  }

  void toggleTheme() {
    switch (_themeModeOption) {
      case ThemeModeOption.system:
        _themeModeOption = ThemeModeOption.light;
        break;
      case ThemeModeOption.light:
        _themeModeOption = ThemeModeOption.dark;
        break;
      case ThemeModeOption.dark:
        _themeModeOption = ThemeModeOption.system;
        break;
    }
    notifyListeners();
  }

  // Get theme data based on brightness
  ThemeData getThemeData(Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: brightness,
      ),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: const CardThemeData(
        elevation: AppConstants.elevation,
      ).copyWith(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadius),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: AppConstants.elevation,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadius),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.smallBorderRadius),
        ),
        filled: true,
      ),
    );
  }

  String get themeModeDisplayName {
    switch (_themeModeOption) {
      case ThemeModeOption.system:
        return 'System';
      case ThemeModeOption.light:
        return 'Light';
      case ThemeModeOption.dark:
        return 'Dark';
    }
  }

  String getSeedColorName(Color color) {
    if (color == const Color(0xFF1976D2)) return 'Blue';
    if (color == const Color(0xFF388E3C)) return 'Green';
    if (color == const Color(0xFFF57C00)) return 'Orange';
    if (color == const Color(0xFF7B1FA2)) return 'Purple';
    if (color == const Color(0xFFD32F2F)) return 'Red';
    if (color == const Color(0xFF00796B)) return 'Teal';
    if (color == const Color(0xFF5E35B1)) return 'Deep Purple';
    if (color == const Color(0xFF303F9F)) return 'Indigo';
    return 'Custom';
  }
}
