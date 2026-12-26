import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/notification_service.dart';
import '../local/local_storage_service.dart';
import '../models/folder_model.dart';
import '../models/note_model.dart';
import '../models/reminder_model.dart';

// Settings State
class SettingsState {
  final ThemeMode themeMode;
  final NoteSortOrder defaultSort;
  final String defaultFolderId;
  final bool autoSave;
  final bool notificationsEnabled;
  final bool startWeekMonday;

  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.defaultSort = NoteSortOrder.newest,
    this.defaultFolderId = '',
    this.autoSave = true,
    this.notificationsEnabled = true,
    this.startWeekMonday = true,
  });

  SettingsState copyWith({
    ThemeMode? themeMode,
    NoteSortOrder? defaultSort,
    String? defaultFolderId,
    bool? autoSave,
    bool? notificationsEnabled,
    bool? startWeekMonday,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      defaultSort: defaultSort ?? this.defaultSort,
      defaultFolderId: defaultFolderId ?? this.defaultFolderId,
      autoSave: autoSave ?? this.autoSave,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      startWeekMonday: startWeekMonday ?? this.startWeekMonday,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(const SettingsState()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt(AppConstants.prefThemeMode) ?? 0;
    final sortIndex = prefs.getInt(AppConstants.prefDefaultSort) ?? 0;
    state = SettingsState(
      themeMode: ThemeMode.values[themeIndex.clamp(0, ThemeMode.values.length - 1)],
      defaultSort: NoteSortOrder.values[sortIndex.clamp(0, NoteSortOrder.values.length - 1)],
      defaultFolderId: prefs.getString(AppConstants.prefDefaultFolder) ?? '',
      autoSave: prefs.getBool(AppConstants.prefAutoSave) ?? true,
      notificationsEnabled:
          prefs.getBool(AppConstants.prefNotificationsEnabled) ?? true,
      startWeekMonday: prefs.getBool(AppConstants.prefStartWeekMonday) ?? true,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.prefThemeMode, mode.index);
  }

  Future<void> setDefaultSort(NoteSortOrder order) async {
    state = state.copyWith(defaultSort: order);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.prefDefaultSort, order.index);
  }

  Future<void> setDefaultFolderId(String id) async {
    state = state.copyWith(defaultFolderId: id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefDefaultFolder, id);
  }

  Future<void> setAutoSave(bool value) async {
    state = state.copyWith(autoSave: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefAutoSave, value);
  }

  Future<void> setNotificationsEnabled(bool value) async {
    state = state.copyWith(notificationsEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefNotificationsEnabled, value);
    if (!value) {
      await NotificationService.instance.cancelAll();
    } else {
      await NotificationService.instance.requestPermissions();
    }
  }

  Future<void> setStartWeekMonday(bool value) async {
    state = state.copyWith(startWeekMonday: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefStartWeekMonday, value);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>(
  (ref) => SettingsNotifier(),
);

// Notes Notifier
class NotesNotifier extends StateNotifier<List<NoteModel>> {
  NotesNotifier() : super(LocalStorageService.instance.getAllNotes());

  void refresh() {
    state = LocalStorageService.instance.getAllNotes();
  }

  Future<void> upsert(NoteModel note) async {
    await LocalStorageService.instance.saveNote(note);
    refresh();
  }

  Future<void> delete(String id) async {
    await LocalStorageService.instance.deleteNote(id);
    refresh();
  }

  Future<void> togglePin(NoteModel note) async {
    await upsert(note.copyWith(
      isPinned: !note.isPinned,
      updatedAt: DateTime.now(),
    ));
  }

  Future<void> toggleFavorite(NoteModel note) async {
    await upsert(note.copyWith(
      isFavorite: !note.isFavorite,
      updatedAt: DateTime.now(),
    ));
  }

  Future<void> moveToFolder(String noteId, String? folderId) async {
    final idx = state.indexWhere((n) => n.id == noteId);
    if (idx == -1) return;
    await upsert(state[idx].copyWith(
      folderId: folderId,
      clearFolderId: folderId == null,
      updatedAt: DateTime.now(),
    ));
  }

  Future<void> clearFolderReference(String folderId) async {
    for (final note in state.where((n) => n.folderId == folderId)) {
      await LocalStorageService.instance.saveNote(
        note.copyWith(clearFolderId: true, updatedAt: DateTime.now()),
      );
    }
    refresh();
  }

  Future<void> clearAll() async {
    state = const [];
  }
}

final notesProvider = StateNotifierProvider<NotesNotifier, List<NoteModel>>(
  (ref) => NotesNotifier(),
);

// Folders Notifier
class FoldersNotifier extends StateNotifier<List<FolderModel>> {
  FoldersNotifier() : super(LocalStorageService.instance.getAllFolders());

  void refresh() {
    state = LocalStorageService.instance.getAllFolders();
  }

  Future<void> upsert(FolderModel folder) async {
    await LocalStorageService.instance.saveFolder(folder);
    refresh();
  }

  Future<void> delete(String id) async {
    await LocalStorageService.instance.deleteFolder(id);
    refresh();
  }

  Future<void> clearAll() async {
    state = const [];
  }
}

final foldersProvider =
    StateNotifierProvider<FoldersNotifier, List<FolderModel>>(
  (ref) => FoldersNotifier(),
);

// Reminders Notifier
class RemindersNotifier extends StateNotifier<List<ReminderModel>> {
  RemindersNotifier() : super(LocalStorageService.instance.getAllReminders());

  void refresh() {
    state = LocalStorageService.instance.getAllReminders();
  }

  Future<void> upsert(
    ReminderModel reminder, {
    required bool globalNotificationsEnabled,
  }) async {
    await LocalStorageService.instance.saveReminder(reminder);
    if (globalNotificationsEnabled &&
        reminder.notificationEnabled &&
        !reminder.isCompleted) {
      await NotificationService.instance.scheduleReminder(
        id: reminder.notificationId,
        title: reminder.title,
        body: reminder.description,
        scheduledDate: reminder.dateTime,
      );
    } else {
      await NotificationService.instance.cancelReminder(reminder.notificationId);
    }
    refresh();
  }

  Future<void> delete(ReminderModel reminder) async {
    await LocalStorageService.instance.deleteReminder(reminder.id);
    await NotificationService.instance.cancelReminder(reminder.notificationId);
    refresh();
  }

  Future<void> clearAll() async {
    await NotificationService.instance.cancelAll();
    state = const [];
  }
}

final remindersProvider =
    StateNotifierProvider<RemindersNotifier, List<ReminderModel>>(
  (ref) => RemindersNotifier(),
);

// UI filter state
final selectedCategoryProvider = StateProvider<String>((ref) => 'All');
final searchQueryProvider = StateProvider<String>((ref) => '');
final sortOrderOverrideProvider = StateProvider<NoteSortOrder?>((ref) => null);
