import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/providers.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/centered_content.dart';
import '../../backup/data/backup_service.dart';

enum _RestoreChoice { merge, replace }

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String? _busyAction;

  bool get _busy => _busyAction != null;

  Future<void> _exportJson() async {
    await _runExport(
      label: 'json',
      extension: 'json',
      mimeType: 'application/json',
      contentBuilder: () => ref.read(backupServiceProvider).exportJson(),
      subject: 'Daily Expense JSON backup',
    );
  }

  Future<void> _exportCsv() async {
    await _runExport(
      label: 'csv',
      extension: 'csv',
      mimeType: 'text/csv',
      contentBuilder: () => ref.read(backupServiceProvider).exportCsv(),
      subject: 'Daily Expense CSV export',
    );
  }

  Future<void> _runExport({
    required String label,
    required String extension,
    required String mimeType,
    required Future<String> Function() contentBuilder,
    required String subject,
  }) async {
    if (_busy) return;
    setState(() => _busyAction = label);
    try {
      final service = ref.read(backupServiceProvider);
      final contents = await contentBuilder();
      final file = await service.writeShareableFile(
        contents: contents,
        extension: extension,
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: mimeType)],
          subject: subject,
          title: subject,
        ),
      );
    } catch (error) {
      if (mounted) _showMessage('Export failed: $error');
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Choose a Daily Expense backup',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (file == null) return;
      if (!mounted) return;
      setState(() => _busyAction = 'restore');

      final contents = utf8.decode(await file.readAsBytes());
      final service = ref.read(backupServiceProvider);
      final preview = await service.inspect(contents);
      if (!mounted) return;
      setState(() => _busyAction = null);

      final choice = await _showRestoreOptions(preview, file.name);
      if (choice == null || !mounted) return;

      if (choice == _RestoreChoice.replace) {
        final confirmed = await _confirmReplace();
        if (confirmed != true || !mounted) return;
      }

      setState(() => _busyAction = 'restore');
      final result = await service.restore(
        contents,
        mode: choice == _RestoreChoice.merge
            ? BackupRestoreMode.merge
            : BackupRestoreMode.replace,
      );
      await ref.read(settingsControllerProvider.notifier).reload();
      if (!mounted) return;
      setState(() => _busyAction = null);
      final skipped = result.skippedExpenses > 0
          ? ' ${result.skippedExpenses} duplicates skipped.'
          : '';
      _showMessage(
        'Restored ${result.importedExpenses} expenses and '
        '${result.importedCategories} categories.$skipped',
      );
    } on BackupException catch (error) {
      if (!mounted) return;
      setState(() => _busyAction = null);
      _showMessage(error.message);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busyAction = null);
      _showMessage('Restore failed: $error');
    }
  }

  Future<_RestoreChoice?> _showRestoreOptions(
    BackupPreview preview,
    String fileName,
  ) {
    return showDialog<_RestoreChoice>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              fileName,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${preview.expenseCount} expenses and '
              '${preview.categoryCount} categories'
              '${preview.exportedAt == null ? '' : ', exported ${formatDate(preview.exportedAt!)}'}.',
            ),
            const SizedBox(height: 16),
            _RestoreOption(
              icon: Icons.merge_type_rounded,
              title: 'Merge',
              description:
                  'Keep existing data and add only new records. Duplicates are skipped.',
              onTap: () => Navigator.of(context).pop(_RestoreChoice.merge),
            ),
            const SizedBox(height: 8),
            _RestoreOption(
              icon: Icons.restore_rounded,
              title: 'Replace all data',
              description:
                  'Delete current expenses and categories, then restore this backup.',
              destructive: true,
              onTap: () => Navigator.of(context).pop(_RestoreChoice.replace),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmReplace() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace all data?'),
        content: const Text(
          'This will permanently remove all expenses and categories currently '
          'on this device, then restore the selected backup. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Replace all'),
          ),
        ],
      ),
    );
  }

  Future<void> _backUpNow() async {
    if (_busy) return;
    setState(() => _busyAction = 'autoBackup');
    final service = ref.read(autoBackupProvider);
    final allowed = await service.ensureAccess();
    final saved = allowed && await service.enableAndSync();
    if (!mounted) return;
    setState(() => _busyAction = null);
    _showMessage(
      saved
          ? 'Local snapshot saved to Downloads/DailyExpense'
          : allowed
          ? 'Could not save the local snapshot. Check storage space.'
          : 'File access is needed to keep the local snapshot.',
    );
  }

  Future<bool?> _confirmDeleteAutoBackup() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete local snapshot?'),
        content: const Text(
          'Removes the auto-backup file from Downloads/DailyExpense. '
          'After an uninstall, your records will no longer be restored '
          'automatically.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAutoBackup() async {
    if (_busy) return;
    final confirmed = await _confirmDeleteAutoBackup();
    if (confirmed != true || !mounted) return;
    setState(() => _busyAction = 'deleteAutoBackup');
    final deleted = await ref.read(autoBackupProvider).deleteSnapshot();
    if (!mounted) return;
    setState(() => _busyAction = null);
    _showMessage(
      deleted
          ? 'Local snapshot deleted. Automatic backup is off until you back up again.'
          : 'Could not delete the local snapshot.',
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        top: false,
        child: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.only(top: 4, bottom: 120),
            children: [
              _SectionLabel(label: 'Appearance'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Theme',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto_outlined),
                              label: Text('System'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_outlined),
                              label: Text('Light'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_outlined),
                              label: Text('Dark'),
                            ),
                          ],
                          selected: {settings.themeMode},
                          showSelectedIcon: false,
                          onSelectionChanged: (selection) async {
                            try {
                              await ref
                                  .read(settingsControllerProvider.notifier)
                                  .setThemeMode(selection.first);
                            } catch (error) {
                              if (mounted) {
                                _showMessage(
                                  'Could not save the theme: $error',
                                );
                              }
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _SectionLabel(label: 'Organise'),
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: _SettingIcon(
                    icon: Icons.category_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text('Categories'),
                  subtitle: const Text('Manage names, icons, and colors'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/categories'),
                ),
              ),
              const SizedBox(height: 22),
              _SectionLabel(label: 'Data & backup'),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: _SettingIcon(
                        icon: Icons.file_upload_outlined,
                        color: scheme.primary,
                      ),
                      title: const Text('Export JSON backup'),
                      subtitle: const Text(
                        'Categories, expenses, and settings in one file',
                      ),
                      trailing: _busyAction == 'json'
                          ? const _SmallSpinner()
                          : const Icon(Icons.chevron_right_rounded),
                      enabled: !_busy,
                      onTap: _exportJson,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: _SettingIcon(
                        icon: Icons.table_view_outlined,
                        color: scheme.tertiary,
                      ),
                      title: const Text('Export CSV'),
                      subtitle: const Text('Open expenses in a spreadsheet'),
                      trailing: _busyAction == 'csv'
                          ? const _SmallSpinner()
                          : const Icon(Icons.chevron_right_rounded),
                      enabled: !_busy,
                      onTap: _exportCsv,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: _SettingIcon(
                        icon: Icons.restore_rounded,
                        color: scheme.secondary,
                      ),
                      title: const Text('Restore from backup'),
                      subtitle: const Text('Merge or replace local data'),
                      trailing: _busyAction == 'restore'
                          ? const _SmallSpinner()
                          : const Icon(Icons.chevron_right_rounded),
                      enabled: !_busy,
                      onTap: _restore,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: _SettingIcon(
                        icon: Icons.cloud_off_outlined,
                        color: scheme.tertiary,
                      ),
                      title: const Text('Back up now'),
                      subtitle: const Text(
                        'Local snapshot in Downloads/DailyExpense',
                      ),
                      trailing: _busyAction == 'autoBackup'
                          ? const _SmallSpinner()
                          : const Icon(Icons.chevron_right_rounded),
                      enabled: !_busy,
                      onTap: _backUpNow,
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: _SettingIcon(
                        icon: Icons.delete_forever_outlined,
                        color: scheme.error,
                      ),
                      title: const Text('Delete local snapshot'),
                      subtitle: const Text(
                        'Stops automatic restore after reinstall',
                      ),
                      trailing: _busyAction == 'deleteAutoBackup'
                          ? const _SmallSpinner()
                          : const Icon(Icons.chevron_right_rounded),
                      enabled: !_busy,
                      onTap: _deleteAutoBackup,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Your records stay on this device. A local snapshot in '
                        'Downloads/DailyExpense survives reinstall; deleting app '
                        'data alone does not remove it. No account, cloud, ads, '
                        'or analytics.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _SectionLabel(label: 'About'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: _SettingIcon(
                        icon: Icons.currency_exchange_rounded,
                        color: scheme.primary,
                      ),
                      title: const Text('Currency'),
                      subtitle: const Text(
                        '${AppConstants.currencyCode} (${AppConstants.currencySymbol})',
                      ),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: _SettingIcon(
                        icon: Icons.info_outline_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                      title: const Text(AppConstants.appName),
                      subtitle: const Text(
                        'Version ${AppConstants.appVersion} · Offline-first',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          letterSpacing: 0.9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _RestoreOption extends StatelessWidget {
  const _RestoreOption({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = destructive ? scheme.error : scheme.primary;
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: destructive ? scheme.error : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingIcon extends StatelessWidget {
  const _SettingIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

class _SmallSpinner extends StatelessWidget {
  const _SmallSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }
}
