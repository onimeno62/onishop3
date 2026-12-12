// Appearance mode controller (D-055 + D-154 §14.17).
//
// Light/Dark/System are modes of the single D-146 skin; there is no second
// skin and no palette picker in Stage 1. The mode persists through the
// approved settings storage and falls back to System when the stored value
// is unreadable (settings §7: valid default fallback).
import 'package:flutter/material.dart';

import '../../features/settings/settings_service.dart';

enum AppThemeMode { light, dark, system }

AppThemeMode parseThemeMode(String? stored) {
  switch (stored) {
    case 'light':
      return AppThemeMode.light;
    case 'dark':
      return AppThemeMode.dark;
    case 'system':
      return AppThemeMode.system;
    default:
      // Load error/unknown value: approved valid default fallback.
      return AppThemeMode.system;
  }
}

class ThemeController extends ValueNotifier<AppThemeMode> {
  ThemeController([super.initial = AppThemeMode.system]);

  SettingsService? _settings;
  bool _wired = false;

  /// Binds persistence once the store exists; safe to call repeatedly.
  Future<void> bind(SettingsService settings) async {
    _settings = settings;
    if (!_wired) {
      _wired = true;
      value = parseThemeMode(await settings.read(SettingKeys.themeMode));
    }
  }

  /// Selecting a mode updates the candidate preview; the caller applies.
  Future<void> apply(AppThemeMode mode) async {
    value = mode;
    final settings = _settings;
    if (settings != null) {
      await settings.write(
        SettingKeys.themeMode,
        switch (mode) {
          AppThemeMode.light => 'light',
          AppThemeMode.dark => 'dark',
          AppThemeMode.system => 'system',
        },
      );
    }
  }

  ThemeMode get materialMode => switch (value) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.system => ThemeMode.system,
      };
}
