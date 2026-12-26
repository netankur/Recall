import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/pdf_export_service.dart';
import '../../core/services/share_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/date_utils_helper.dart';
import '../../core/utils/helpers.dart';
import '../../data/models/note_model.dart';
import '../../data/repositories/app_providers.dart';
import '../../shared/widgets/app_bottom_sheet.dart';

class NoteEditorScreen extends ConsumerStatefulWidget {
  final NoteModel? existingNote;
  final NoteType initialType;
  final String? initialFolderId;
  final String? initialCategory;

  const NoteEditorScreen({
    super.key,
    this.existingNote,
    this.initialType = NoteType.text,
    this.initialFolderId,
    this.initialCategory,
  });

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  final _uuid = const Uuid();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final TextEditingController _urlController;
  late final TextEditingController _tagController;
  late final TextEditingController _checklistInputController;

  late String _id;
  late NoteType _type;
  late String _category;
  String? _folderId;
  late List<String> _tags;
  late List<ChecklistItem> _checklist;
  late bool _isPinned;
  late bool _isFavorite;
  late bool _isLocked;
  late DateTime _createdAt;
  late DateTime _updatedAt;
  bool _hasChanges = false;
  String? _urlError;

  static const _categories = ['General', 'Work', 'Personal', 'Ideas'];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingNote;
    final now = DateTime.now();

    _id = existing?.id ?? _uuid.v4();
    _type = existing?.type ?? widget.initialType;
    _category = existing?.category ?? widget.initialCategory ?? 'General';
    _folderId = existing?.folderId ?? widget.initialFolderId;
    _tags = List<String>.from(existing?.tags ?? const []);
    _checklist = List<ChecklistItem>.from(existing?.checklist ?? const []);
    _isPinned = existing?.isPinned ?? false;
    _isFavorite = existing?.isFavorite ?? false;
    _isLocked = existing?.isLocked ?? false;
    _createdAt = existing?.createdAt ?? now;
    _updatedAt = existing?.updatedAt ?? now;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _contentController = TextEditingController(text: existing?.content ?? '');
    _urlController = TextEditingController(text: existing?.url ?? '');
    _tagController = TextEditingController();
    _checklistInputController = TextEditingController();

    _titleController.addListener(_markChanged);
    _contentController.addListener(_markChanged);
    _urlController.addListener(_markChanged);
  }

  void _markChanged() {
    if (_isLocked) return;
    if (!_hasChanges) setState(() => _hasChanges = true);
    if (_urlError != null && _urlController.text.isNotEmpty) {
      setState(() => _urlError = null);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _urlController.dispose();
    _tagController.dispose();
    _checklistInputController.dispose();
    super.dispose();
  }

  bool get _hasAnyContent {
    return _titleController.text.trim().isNotEmpty ||
        _contentController.text.trim().isNotEmpty ||
        _urlController.text.trim().isNotEmpty ||
        _checklist.isNotEmpty;
  }

  NoteModel _buildNote() {
    final now = DateTime.now();
    return NoteModel(
      id: _id,
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      type: _type,
      category: _category,
      folderId: _folderId,
      tags: _tags,
      checklist: _checklist,
      url: _type == NoteType.url && _urlController.text.trim().isNotEmpty
          ? UrlUtils.normalizeUrl(_urlController.text.trim())
          : null,
      isPinned: _isPinned,
      isFavorite: _isFavorite,
      isLocked: _isLocked,
      createdAt: _createdAt,
      updatedAt: now,
    );
  }

  Future<bool> _save({bool showFeedback = false}) async {
    if (!_hasAnyContent) return true;

    if (_type == NoteType.url) {
      final rawUrl = _urlController.text.trim();
      if (rawUrl.isEmpty || !UrlUtils.isValidUrl(rawUrl)) {
        setState(() => _urlError = 'Please enter a valid website URL');
        return false;
      }
    }

    final note = _buildNote();
    await ref.read(notesProvider.notifier).upsert(note);
    _updatedAt = note.updatedAt;
    _hasChanges = false;
    if (showFeedback && mounted) {
      AppToast.show(context, 'Saved locally');
    }
    return true;
  }

  Future<void> _toggleLock() async {
    final next = !_isLocked;
    setState(() {
      _isLocked = next;
      _hasChanges = true;
    });
    if (_hasAnyContent) {
      await _save();
    }
    if (mounted) {
      AppToast.show(
        context,
        next ? 'Note locked (read-only)' : 'Note unlocked',
        type: ToastType.info,
      );
    }
  }

  Future<void> _onBackPressed() async {
    final autoSave = ref.read(settingsProvider).autoSave;
    if (autoSave && _hasAnyContent && !_isLocked) {
      final ok = await _save();
      if (!ok) return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _deleteNote() async {
    final confirm = await AppBottomSheet.confirm(
      context,
      title: 'Delete note?',
      message: 'This note will be permanently removed from Recall.',
    );
    if (confirm) {
      await ref.read(notesProvider.notifier).delete(_id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  void _addChecklistItem() {
    if (_isLocked) return;
    final text = _checklistInputController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _checklist.add(ChecklistItem(id: _uuid.v4(), text: text));
      _checklistInputController.clear();
      _hasChanges = true;
    });
  }

  void _openOrganizeSheet() {
    if (_isLocked) {
      AppToast.show(context, 'Unlock note to edit details', type: ToastType.info);
      return;
    }
    final folders = ref.read(foldersProvider);
    AppBottomSheet.show(
      context,
      title: 'Organize note',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          void addTag() {
            final tag = _tagController.text.trim().replaceAll('#', '');
            if (tag.isEmpty || _tags.contains(tag)) return;
            setState(() {
              _tags.add(tag);
              _tagController.clear();
              _hasChanges = true;
            });
            setSheetState(() {});
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Category',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _categories.map((cat) {
                  final selected = _category == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _category = cat;
                        _hasChanges = true;
                      });
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              if (folders.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Folder',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  value:
                      folders.any((f) => f.id == _folderId) ? _folderId : null,
                  decoration: const InputDecoration(
                    isDense: true,
                    prefixIcon: Icon(Icons.folder_outlined, size: 18),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('No folder'),
                    ),
                    ...folders.map(
                      (f) => DropdownMenuItem<String?>(
                        value: f.id,
                        child: Text(f.name),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _folderId = value;
                      _hasChanges = true;
                    });
                    setSheetState(() {});
                  },
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'Tags',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 8),
              if (_tags.isNotEmpty) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _tags
                      .map(
                        (tag) => InputChip(
                          label: Text('#$tag'),
                          onDeleted: () {
                            setState(() {
                              _tags.remove(tag);
                              _hasChanges = true;
                            });
                            setSheetState(() {});
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _tagController,
                      decoration: const InputDecoration(
                        hintText: 'Add tag (e.g. ideas)',
                        isDense: true,
                      ),
                      onSubmitted: (_) => addTag(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: addTag,
                    child: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Done'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final folders = ref.watch(foldersProvider);
    final folderName = folders
        .where((f) => f.id == _folderId)
        .map((f) => f.name)
        .firstOrNull;
    final completed = _checklist.where((e) => e.isCompleted).length;
    final pending = _checklist.length - completed;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBackPressed();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: _onBackPressed,
          ),
          title: Text(
            _type == NoteType.checklist
                ? 'Checklist'
                : _type == NoteType.url
                    ? 'Saved Link'
                    : 'Note',
            style: const TextStyle(fontSize: 17),
          ),
          actions: [
            IconButton(
              tooltip: _isLocked ? 'Unlock note' : 'Lock note',
              icon: Icon(
                _isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                color: _isLocked ? theme.colorScheme.primary : null,
                size: 21,
              ),
              onPressed: _toggleLock,
            ),
            IconButton(
              tooltip: _isPinned ? 'Unpin' : 'Pin',
              icon: Icon(
                _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                color: _isPinned ? theme.colorScheme.primary : null,
                size: 21,
              ),
              onPressed: () => setState(() {
                _isPinned = !_isPinned;
                _hasChanges = true;
              }),
            ),
            IconButton(
              tooltip: _isFavorite ? 'Remove favorite' : 'Favorite',
              icon: Icon(
                _isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: _isFavorite ? AppColors.rose : null,
                size: 21,
              ),
              onPressed: () => setState(() {
                _isFavorite = !_isFavorite;
                _hasChanges = true;
              }),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 21),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onSelected: (value) async {
                if (value == 'share') {
                  final text = _buildNote().toShareText();
                  if (text.isEmpty) return;
                  await ShareService.shareText(
                    text,
                    subject: _titleController.text.trim().isEmpty
                        ? AppConstants.appName
                        : _titleController.text.trim(),
                  );
                } else if (value == 'pdf') {
                  try {
                    await PdfExportService.exportAndShare(_buildNote());
                  } catch (e) {
                    if (mounted) {
                      AppToast.show(
                        context,
                        'Could not export PDF',
                        type: ToastType.error,
                      );
                    }
                  }
                } else if (value == 'organize') {
                  _openOrganizeSheet();
                } else if (value == 'delete') {
                  await _deleteNote();
                }
              },
              itemBuilder: (_) => [
                if (!_isLocked)
                  const PopupMenuItem(
                    value: 'organize',
                    child: Text('Category & tags'),
                  ),
                const PopupMenuItem(value: 'share', child: Text('Share')),
                const PopupMenuItem(
                  value: 'pdf',
                  child: Text('Export as PDF'),
                ),
                if (widget.existingNote != null)
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Delete',
                      style: TextStyle(color: AppColors.rose),
                    ),
                  ),
              ],
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 100),
          children: [
            if (_isLocked) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_rounded,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Locked • Read-only mode',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Clean Title field
            TextField(
              controller: _titleController,
              readOnly: _isLocked,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
              decoration: const InputDecoration(
                hintText: 'Title',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.zero,
              ),
              textCapitalization: TextCapitalization.sentences,
            ),

            // Minimal compact metadata pills (Category • Folder • Tags)
            const SizedBox(height: 6),
            InkWell(
              onTap: _openOrganizeSheet,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _MiniPill(
                      icon: Icons.label_outline_rounded,
                      label: _category,
                      color: theme.colorScheme.primary,
                    ),
                    if (folderName != null)
                      _MiniPill(
                        icon: Icons.folder_outlined,
                        label: folderName,
                        color: AppColors.lavender,
                      ),
                    ..._tags.map(
                      (tag) => _MiniPill(
                        label: '#$tag',
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.65),
                      ),
                    ),
                    if (!_isLocked)
                      Icon(
                        Icons.edit_outlined,
                        size: 14,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.4),
                      ),
                  ],
                ),
              ),
            ),

            const Divider(height: 22),

            // Type-specific content
            if (_type == NoteType.url) ...[
              TextField(
                controller: _urlController,
                readOnly: _isLocked,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: 'Website URL',
                  hintText: 'https://example.com',
                  isDense: true,
                  prefixIcon: const Icon(Icons.link_rounded, size: 19),
                  errorText: _urlError,
                  suffixIcon: IconButton(
                    tooltip: 'Open in browser',
                    icon: const Icon(Icons.open_in_new_rounded, size: 19),
                    onPressed: () async {
                      final raw = _urlController.text.trim();
                      if (!UrlUtils.isValidUrl(raw)) {
                        setState(() => _urlError = 'Enter a valid URL first');
                        return;
                      }
                      await ShareService.openUrl(raw);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            if (_type == NoteType.checklist) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$completed completed • $pending pending',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.mint,
                          ),
                        ),
                        Text(
                          _checklist.isEmpty
                              ? '0%'
                              : '${((completed / _checklist.length) * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.mint,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _checklist.isEmpty
                            ? 0
                            : completed / _checklist.length,
                        minHeight: 6,
                        backgroundColor: AppColors.mint.withValues(alpha: 0.2),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.mint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ..._checklist.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    dense: true,
                    leading: IconButton(
                      onPressed: _isLocked
                          ? null
                          : () => setState(() {
                                _checklist[index] = item.copyWith(
                                  isCompleted: !item.isCompleted,
                                );
                                _hasChanges = true;
                              }),
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          item.isCompleted
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          key: ValueKey(item.isCompleted),
                          color: item.isCompleted
                              ? AppColors.mint
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                    title: Text(
                      item.text,
                      style: TextStyle(
                        decoration: item.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        color: item.isCompleted
                            ? theme.colorScheme.onSurface.withValues(alpha: 0.45)
                            : null,
                      ),
                    ),
                    trailing: _isLocked
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () => setState(() {
                              _checklist.removeAt(index);
                              _hasChanges = true;
                            }),
                          ),
                  ),
                );
              }),
              if (!_isLocked) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _checklistInputController,
                        decoration: const InputDecoration(
                          hintText: 'Add checklist item...',
                          isDense: true,
                        ),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addChecklistItem(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _addChecklistItem,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ],
            ] else ...[
              TextField(
                controller: _contentController,
                readOnly: _isLocked,
                maxLines: null,
                minLines: 14,
                textCapitalization: TextCapitalization.sentences,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
                decoration: InputDecoration(
                  hintText: _type == NoteType.url
                      ? 'Add a short description or takeaway...'
                      : 'Start writing your thoughts...',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],

            const SizedBox(height: 24),
            Text(
              'Updated ${DateUtilsHelper.formatRelative(_updatedAt)} • '
              'Created ${DateUtilsHelper.formatDateOnly(_createdAt)}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
        floatingActionButton: _isLocked
            ? null
            : FloatingActionButton.extended(
                onPressed: () => _save(showFeedback: true),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Save'),
              ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color color;

  const _MiniPill({
    this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
