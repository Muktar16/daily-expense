import 'dart:async';
import 'dart:convert';

import '../../../database/app_database.dart';
import 'backup_service.dart';
import 'local_backup_store.dart';

/// Result of the one-time startup restore attempt.
enum AutoRestoreOutcome {
  /// Nothing to restore, or the app has already been through this step.
  nothing,

  /// A snapshot was read and replaced the empty database.
  restored,

  /// The database is empty but shared-storage access is missing, so the app
  /// cannot tell whether a snapshot exists. The UI should ask the user.
  needsPermission,
}

/// Keeps a local JSON snapshot in public storage and restores it on a fresh
/// install. Everything stays on the device; nothing is uploaded.
class AutoBackupService {
  AutoBackupService({
    required this.database,
    required this.backupService,
    required this.store,
  });

  final AppDatabase database;
  final BackupService backupService;
  final LocalBackupStore store;

  static const String initializedSetting = 'localBackupInitialized';
  static const String enabledSetting = 'autoBackupEnabled';

  Timer? _debounce;
  String? _lastSynced;
  bool _watching = false;
  bool _suspended = false;

  /// A marker in the database distinguishes a genuinely fresh install from a
  /// list the user emptied on purpose.
  Future<AutoRestoreOutcome> restoreOnFreshInstall() async {
    final settings = await database.readSettings();
    if (settings[initializedSetting] == '1') {
      return AutoRestoreOutcome.nothing;
    }
    if (!await store.isSupported()) {
      await _markInitialized();
      return AutoRestoreOutcome.nothing;
    }
    if ((await database.allExpenses()).isNotEmpty) {
      await _markInitialized();
      return AutoRestoreOutcome.nothing;
    }
    if (!await store.hasReadPermission()) {
      // Do not mark the install as initialised: the user may still grant
      // access and restore the snapshot.
      return AutoRestoreOutcome.needsPermission;
    }
    return _restoreFromSnapshot();
  }

  /// Asks Android for shared-storage access and then retries the restore.
  Future<AutoRestoreOutcome> grantAccessAndRestore() async {
    if (!await store.hasReadPermission()) {
      final granted = await store.requestReadPermission();
      if (!granted) return AutoRestoreOutcome.needsPermission;
    }
    return _restoreFromSnapshot();
  }

  Future<bool> ensureAccess() async {
    if (await store.hasReadPermission()) return true;
    return store.requestReadPermission();
  }

  Future<AutoRestoreOutcome> _restoreFromSnapshot() async {
    try {
      final json = await store.read();
      if (json != null && json.isNotEmpty) {
        final preview = await backupService.inspect(json);
        if (preview.expenseCount > 0) {
          await backupService.restore(json, mode: BackupRestoreMode.replace);
          _lastSynced = json;
          await _markInitialized();
          return AutoRestoreOutcome.restored;
        }
      }
    } catch (_) {
      // A corrupt or unreadable snapshot must never block app startup.
    }
    await _markInitialized();
    return AutoRestoreOutcome.nothing;
  }

  /// The user declined the access prompt. Any older snapshot stays on disk
  /// untouched, and future writes create a separate snapshot instead of
  /// silently replacing it.
  Future<void> startFresh() => _markInitialized();

  Future<void> _markInitialized() =>
      database.writeSetting(initializedSetting, '1');

  /// Watches all local data changes and keeps the snapshot up to date.
  void startWatching() {
    if (_watching) return;
    _watching = true;
    database.select(database.expenses).watch().listen(_scheduleSync);
    database.select(database.categories).watch().listen(_scheduleSync);
    database.select(database.settings).watch().listen(_scheduleSync);
    unawaited(syncNow());
  }

  void _scheduleSync(dynamic _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      unawaited(syncNow());
    });
  }

  Future<bool> syncNow() async {
    if (_suspended) return false;
    try {
      final settings = await database.readSettings();
      if (settings[enabledSetting] == '0') return false;
      final json = await backupService.exportJson();
      if (json == _lastSynced) return true;
      if (await _wouldOverwriteWithEmpty(json)) return false;
      final saved = await store.write(json);
      if (saved) _lastSynced = json;
      return saved;
    } catch (_) {
      return false;
    }
  }

  /// Never let an unexpectedly empty database replace a populated snapshot.
  /// A deliberate "delete everything" is still possible from Settings, which
  /// writes an explicit tombstone instead.
  Future<bool> _wouldOverwriteWithEmpty(String json) async {
    try {
      final next = jsonDecode(json) as Map<String, dynamic>;
      if ((next['expenses'] as List?)?.isNotEmpty ?? false) return false;
      final existing = await store.read();
      if (existing == null || existing.isEmpty) return false;
      final current = jsonDecode(existing) as Map<String, dynamic>;
      return (current['expenses'] as List?)?.isNotEmpty ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Re-enables automatic backups and writes a fresh snapshot.
  Future<bool> enableAndSync() async {
    _suspended = false;
    _lastSynced = null;
    await database.writeSetting(enabledSetting, '1');
    return syncNow();
  }

  /// Disables automatic backups and removes the snapshot. An empty tombstone is
  /// written before deleting the file so even an undeletable copy can never
  /// restore the old records.
  Future<bool> deleteSnapshot() async {
    _debounce?.cancel();
    _suspended = true;
    await database.writeSetting(enabledSetting, '0');
    var wroteTombstone = false;
    try {
      final current =
          jsonDecode(await backupService.exportJson()) as Map<String, dynamic>;
      current['expenses'] = <dynamic>[];
      current['exportedAt'] = DateTime.now().toIso8601String();
      final settings =
          (current['settings'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{};
      settings[initializedSetting] = '1';
      settings[enabledSetting] = '0';
      current['settings'] = settings;
      wroteTombstone = await store.write(
        const JsonEncoder.withIndent('  ').convert(current),
      );
    } catch (_) {
      // Even when serialisation fails we still try to delete the file.
    }
    final deleted = await store.delete();
    return wroteTombstone || deleted;
  }

  void dispose() {
    _debounce?.cancel();
  }
}
