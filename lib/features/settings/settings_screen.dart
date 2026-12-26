import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../data/local/local_storage_service.dart';
import '../../data/models/note_model.dart';
import '../../data/repositories/app_providers.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../about/about_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light Mode';
      case ThemeMode.dark:
        return 'Dark Mode';
      case ThemeMode.system:
        return 'System Default';
    }
  }

  String _sortLabel(NoteSortOrder order) {
    switch (order) {
      case NoteSortOrder.newest:
        return 'Newest first';
      case NoteSortOrder.oldest:
        return 'Oldest first';
      case NoteSortOrder.alphabetical:
        return 'Alphabetical';
    }
  }

  Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
    final ok = await AppBottomSheet.confirm(
      context,
      title: 'Clear all data?',
      message:
          'This will permanently remove all notes, folders, and reminders stored on this device.',
      confirmLabel: 'Clear All',
    );
    if (ok) {
      await LocalStorageService.instance.clearAllData();
      await ref.read(notesProvider.notifier).clearAll();
      await ref.read(foldersProvider.notifier).clearAll();
      await ref.read(remindersProvider.notifier).clearAll();
      if (context.mounted) {
        AppToast.show(context, 'All local data cleared', type: ToastType.info);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final notesCount = ref.watch(notesProvider).length;
    final foldersCount = ref.watch(foldersProvider).length;
    final kb = (LocalStorageService.instance.estimatedBytes / 1024)
        .toStringAsFixed(1);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          _SectionLabel('Appearance'),
          Card(
            child: Column(
              children: ThemeMode.values.map((mode) {
                final selected = settings.themeMode == mode;
                return RadioListTile<ThemeMode>(
                  title: Text(_themeLabel(mode)),
                  value: mode,
                  groupValue: settings.themeMode,
                  secondary: Icon(
                    mode == ThemeMode.light
                        ? Icons.light_mode_outlined
                        : mode == ThemeMode.dark
                            ? Icons.dark_mode_outlined
                            : Icons.brightness_auto_outlined,
                    color: selected ? theme.colorScheme.primary : null,
                  ),
                  onChanged: (v) {
                    if (v != null) {
                      ref.read(settingsProvider.notifier).setThemeMode(v);
                    }
                  },
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel('General'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.sort_rounded),
                  title: const Text('Default note sorting'),
                  subtitle: Text(_sortLabel(settings.defaultSort)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => AppBottomSheet.show(
                    context,
                    title: 'Default sorting',
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: NoteSortOrder.values
                          .map(
                            (order) => ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              title: Text(_sortLabel(order)),
                              trailing: settings.defaultSort == order
                                  ? Icon(
                                      Icons.check_rounded,
                                      color: theme.colorScheme.primary,
                                    )
                                  : null,
                              onTap: () {
                                ref
                                    .read(settingsProvider.notifier)
                                    .setDefaultSort(order);
                                Navigator.pop(context);
                              },
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                const Divider(indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.save_outlined),
                  title: const Text('Auto-save notes'),
                  subtitle: const Text('Save changes automatically on exit'),
                  value: settings.autoSave,
                  onChanged: (v) =>
                      ref.read(settingsProvider.notifier).setAutoSave(v),
                ),
                const Divider(indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.calendar_view_week_rounded),
                  title: const Text('Start week on Monday'),
                  value: settings.startWeekMonday,
                  onChanged: (v) =>
                      ref.read(settingsProvider.notifier).setStartWeekMonday(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel('Notifications'),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined),
              title: const Text('Enable reminders'),
              subtitle: const Text('Local device notifications for scheduled tasks'),
              value: settings.notificationsEnabled,
              onChanged: (v) => ref
                  .read(settingsProvider.notifier)
                  .setNotificationsEnabled(v),
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel('Data & Storage'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.notes_rounded),
                  title: const Text('Total saved notes'),
                  trailing: Text('$notesCount'),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: const Text('Total folders'),
                  trailing: Text('$foldersCount'),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.storage_rounded),
                  title: const Text('Local storage used'),
                  trailing: Text('$kb KB'),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined,
                      color: AppColors.rose),
                  title: const Text(
                    'Clear application data',
                    style: TextStyle(color: AppColors.rose),
                  ),
                  onTap: () => _confirmClearAll(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel('About'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('About Recall'),
              subtitle: const Text(
                'Version ${AppConstants.appVersion} • ${AppConstants.developer}',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
        ),
      ),
    );
  }
}
