import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'app/bootstrap.dart';
import 'database/app_database.dart';
import 'features/backup/data/auto_backup_service.dart';
import 'features/backup/data/backup_service.dart';
import 'features/backup/data/local_backup_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'en_US';

  final database = AppDatabase();
  final backupService = BackupService(database);
  final autoBackup = AutoBackupService(
    database: database,
    backupService: backupService,
    store: LocalBackupStore(),
  );

  runApp(AppBootstrap(database: database, autoBackup: autoBackup));
}
