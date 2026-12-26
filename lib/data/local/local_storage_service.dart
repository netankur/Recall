import 'dart:convert';
import 'package:hive_ce_flutter/hive_flutter.dart';
import '../../core/constants/app_constants.dart';
import '../models/folder_model.dart';
import '../models/note_model.dart';
import '../models/reminder_model.dart';

class LocalStorageService {
  LocalStorageService._();
  static final LocalStorageService instance = LocalStorageService._();

  late Box<String> _notesBox;
  late Box<String> _foldersBox;
  late Box<String> _remindersBox;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    await Hive.initFlutter();
    _notesBox = await Hive.openBox<String>(AppConstants.notesBox);
    _foldersBox = await Hive.openBox<String>(AppConstants.foldersBox);
    _remindersBox = await Hive.openBox<String>(AppConstants.remindersBox);
    _initialized = true;
  }

  // Notes CRUD
  List<NoteModel> getAllNotes() {
    return _notesBox.values
        .map((raw) => NoteModel.fromMap(jsonDecode(raw) as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveNote(NoteModel note) async {
    await _notesBox.put(note.id, jsonEncode(note.toMap()));
  }

  Future<void> deleteNote(String id) async {
    await _notesBox.delete(id);
  }

  // Folders CRUD
  List<FolderModel> getAllFolders() {
    return _foldersBox.values
        .map((raw) =>
            FolderModel.fromMap(jsonDecode(raw) as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveFolder(FolderModel folder) async {
    await _foldersBox.put(folder.id, jsonEncode(folder.toMap()));
  }

  Future<void> deleteFolder(String id) async {
    await _foldersBox.delete(id);
  }

  // Reminders CRUD
  List<ReminderModel> getAllReminders() {
    return _remindersBox.values
        .map((raw) =>
            ReminderModel.fromMap(jsonDecode(raw) as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveReminder(ReminderModel reminder) async {
    await _remindersBox.put(reminder.id, jsonEncode(reminder.toMap()));
  }

  Future<void> deleteReminder(String id) async {
    await _remindersBox.delete(id);
  }

  Future<void> clearAllData() async {
    await _notesBox.clear();
    await _foldersBox.clear();
    await _remindersBox.clear();
  }

  int get estimatedBytes {
    int total = 0;
    for (final v in _notesBox.values) {
      total += v.length;
    }
    for (final v in _foldersBox.values) {
      total += v.length;
    }
    for (final v in _remindersBox.values) {
      total += v.length;
    }
    return total;
  }
}
