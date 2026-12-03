import '../../../database/app_database.dart';
import '../domain/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<AppSettings> load() async {
    final values = await _db.readSettings();
    return AppSettings.fromMap(values);
  }

  Future<void> save(AppSettings settings) =>
      _db.writeSettings(settings.toMap());
}
