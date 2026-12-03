import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/settings_repository.dart';
import '../domain/app_settings.dart';

class SettingsController extends StateNotifier<AppSettings> {
  SettingsController(this._repository, AppSettings initial) : super(initial);

  final SettingsRepository _repository;

  Future<void> setThemeMode(ThemeMode mode) async {
    final updated = state.copyWith(themeMode: mode);
    state = updated;
    await _repository.save(updated);
  }

  Future<void> reload() async {
    state = await _repository.load();
  }
}
