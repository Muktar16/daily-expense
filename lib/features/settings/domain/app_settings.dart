import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';

/// Lightweight, persisted application preferences.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.currency = AppConstants.currencyCode,
    this.firstDayOfWeek = DateTime.monday,
  });

  final ThemeMode themeMode;
  final String currency;
  final int firstDayOfWeek;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? currency,
    int? firstDayOfWeek,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      currency: currency ?? this.currency,
      firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
    );
  }

  Map<String, String> toMap() => {
    'themeMode': themeMode.name,
    'currency': currency,
    'firstDayOfWeek': firstDayOfWeek.toString(),
  };

  factory AppSettings.fromMap(Map<String, String> values) {
    final themeName = values['themeMode'];
    final themeMode = ThemeMode.values.where((mode) => mode.name == themeName);
    return AppSettings(
      themeMode: themeMode.isEmpty ? ThemeMode.system : themeMode.first,
      currency: values['currency'] ?? AppConstants.currencyCode,
      firstDayOfWeek:
          int.tryParse(values['firstDayOfWeek'] ?? '') ?? DateTime.monday,
    );
  }
}
