import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';

class ThemeSettingsDialog extends StatefulWidget {
  const ThemeSettingsDialog({super.key});

  @override
  State<ThemeSettingsDialog> createState() => _ThemeSettingsDialogState();
}

class _ThemeSettingsDialogState extends State<ThemeSettingsDialog> {
  late ThemeModeOption _selectedThemeMode;
  late Color _selectedColor;

  @override
  void initState() {
    super.initState();
    final themeProvider = context.read<ThemeProvider>();
    _selectedThemeMode = themeProvider.themeModeOption;
    _selectedColor = themeProvider.seedColor;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Theme Settings'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Theme Mode Selection
            const Text(
              'Theme Mode',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppConstants.smallPadding),
            _buildThemeModeSelector(),

            const SizedBox(height: AppConstants.defaultPadding),

            // Color Scheme Selection
            const Text(
              'Color Scheme',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppConstants.smallPadding),
            _buildColorSelector(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _applySettings,
          child: const Text('Apply'),
        ),
      ],
    );
  }

  Widget _buildThemeModeSelector() {
    return Column(
      children: ThemeModeOption.values.map((mode) {
        return RadioListTile<ThemeModeOption>(
          title: Text(_getThemeModeDisplayName(mode)),
          subtitle: Text(_getThemeModeDescription(mode)),
          value: mode,
          groupValue: _selectedThemeMode,
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedThemeMode = value);
            }
          },
          contentPadding: EdgeInsets.zero,
          dense: true,
        );
      }).toList(),
    );
  }

  Widget _buildColorSelector() {
    return Wrap(
      spacing: AppConstants.smallPadding,
      runSpacing: AppConstants.smallPadding,
      children: ThemeProvider.availableColors.map((color) {
        return _buildColorOption(color);
      }).toList(),
    );
  }

  Widget _buildColorOption(Color color) {
    final isSelected = _selectedColor == color;
    final themeProvider = context.watch<ThemeProvider>();

    return InkWell(
      onTap: () => setState(() => _selectedColor = color),
      borderRadius: BorderRadius.circular(AppConstants.borderRadius),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppConstants.borderRadius),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outline.withOpacity(0.3),
            width: isSelected ? 3 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    blurRadius: 8,
                    spreadRadius: 2,
                  )
                ]
              : null,
        ),
        child: isSelected
            ? Icon(
                Icons.check,
                color: color.computeLuminance() > 0.5
                    ? Colors.black
                    : Colors.white,
              )
            : null,
      ),
    );
  }

  String _getThemeModeDisplayName(ThemeModeOption mode) {
    switch (mode) {
      case ThemeModeOption.system:
        return 'System';
      case ThemeModeOption.light:
        return 'Light';
      case ThemeModeOption.dark:
        return 'Dark';
    }
  }

  String _getThemeModeDescription(ThemeModeOption mode) {
    switch (mode) {
      case ThemeModeOption.system:
        return 'Follows your system theme';
      case ThemeModeOption.light:
        return 'Always use light theme';
      case ThemeModeOption.dark:
        return 'Always use dark theme';
    }
  }

  void _applySettings() {
    final themeProvider = context.read<ThemeProvider>();
    themeProvider.setThemeMode(_selectedThemeMode);
    themeProvider.setSeedColor(_selectedColor);
    Navigator.of(context).pop();
  }
}
