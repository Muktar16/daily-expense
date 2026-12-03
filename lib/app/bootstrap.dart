import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../features/backup/data/auto_backup_service.dart';
import '../features/settings/data/settings_repository.dart';
import '../features/settings/domain/app_settings.dart';
import 'app.dart';
import 'providers.dart';
import 'theme/app_theme.dart';

/// Restores the offline snapshot before the real app is built. On a reinstall
/// Android has to grant shared-storage access first, so the user gets one
/// clear prompt instead of silently starting with an empty database.
class AppBootstrap extends StatefulWidget {
  const AppBootstrap({
    super.key,
    required this.database,
    required this.autoBackup,
  });

  final AppDatabase database;
  final AutoBackupService autoBackup;

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  AppSettings? _settings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  Future<void> _prepare() async {
    final autoBackup = widget.autoBackup;
    try {
      var outcome = await autoBackup.restoreOnFreshInstall();
      if (outcome == AutoRestoreOutcome.needsPermission && mounted) {
        final allow = await _askToRestore();
        if (allow == true) {
          outcome = await autoBackup.grantAccessAndRestore();
          if (outcome == AutoRestoreOutcome.needsPermission) {
            await autoBackup.startFresh();
          }
        } else {
          await autoBackup.startFresh();
        }
      }
    } catch (_) {
      // Startup must never be blocked by backup trouble.
    }

    autoBackup.startWatching();
    AppSettings settings = const AppSettings();
    try {
      settings = await SettingsRepository(widget.database).load();
    } catch (_) {
      // Fall back to defaults; settings can still be saved from the UI.
    }
    if (!mounted) return;
    setState(() => _settings = settings);
  }

  Future<bool?> _askToRestore() {
    final navigatorContext = _navigatorKey.currentContext;
    if (navigatorContext == null) return Future.value(false);
    return showDialog<bool>(
      context: navigatorContext,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Restore your records?'),
        content: const Text(
          'Daily Expense keeps a local snapshot in Downloads/DailyExpense so '
          'your history survives a reinstall. Android needs file access to '
          'read it. Nothing leaves this device.\n\n'
          'New to the app? Choose Start fresh.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Start fresh'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Allow access'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    if (settings == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigatorKey,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(widget.database),
        autoBackupProvider.overrideWithValue(widget.autoBackup),
        initialSettingsProvider.overrideWithValue(settings),
      ],
      child: const DailyExpenseApp(),
    );
  }
}
