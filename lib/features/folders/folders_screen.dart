import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/services/share_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/helpers.dart';
import '../../data/models/folder_model.dart';
import '../../data/models/note_model.dart';
import '../../data/repositories/app_providers.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/note_card.dart';
import '../notes/note_editor_screen.dart';

class FoldersScreen extends ConsumerWidget {
  const FoldersScreen({super.key});

  void _showFolderDialog(
    BuildContext context,
    WidgetRef ref, {
    FolderModel? existing,
  }) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    int selectedColor =
        existing?.colorValue ?? AppColors.folderPalette.first.toARGB32();
    int selectedIcon =
        existing?.iconCodePoint ?? IconUtils.folderIcons.first.codePoint;

    AppBottomSheet.show(
      context,
      title: existing == null ? 'New Folder' : 'Edit Folder',
      child: StatefulBuilder(
        builder: (ctx, setDialogState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Folder name',
                    hintText: 'e.g. Travel, Projects',
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 16),
                const Text('Color', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppColors.folderPalette.map((color) {
                    final value = color.toARGB32();
                    final isSelected = selectedColor == value;
                    return GestureDetector(
                      onTap: () => setDialogState(() => selectedColor = value),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.white, width: 3)
                              : null,
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.5),
                                    blurRadius: 6,
                                  )
                                ]
                              : null,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white, size: 16)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text('Icon', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: IconUtils.folderIcons.map((icon) {
                    final isSelected = selectedIcon == icon.codePoint;
                    return InkWell(
                      onTap: () =>
                          setDialogState(() => selectedIcon = icon.codePoint),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Color(selectedColor).withValues(alpha: 0.18)
                              : Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: isSelected
                              ? Border.all(color: Color(selectedColor))
                              : null,
                        ),
                        child: Icon(
                          icon,
                          size: 20,
                          color: isSelected ? Color(selectedColor) : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final name = nameController.text.trim();
                          if (name.isEmpty) return;
                          final folder = FolderModel(
                            id: existing?.id ?? const Uuid().v4(),
                            name: name,
                            colorValue: selectedColor,
                            iconCodePoint: selectedIcon,
                            createdAt: existing?.createdAt ?? DateTime.now(),
                          );
                          await ref.read(foldersProvider.notifier).upsert(folder);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(existing == null ? 'Create' : 'Save'),
                      ),
                    ),
                  ],
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteFolder(
    BuildContext context,
    WidgetRef ref,
    FolderModel folder,
  ) async {
    final ok = await AppBottomSheet.confirm(
      context,
      title: 'Delete folder?',
      message:
          'Notes inside "${folder.name}" will remain safe and uncategorized.',
    );
    if (ok) {
      await ref.read(notesProvider.notifier).clearFolderReference(folder.id);
      await ref.read(foldersProvider.notifier).delete(folder.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folders = ref.watch(foldersProvider);
    final notes = ref.watch(notesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Folders')),
      body: folders.isEmpty
          ? EmptyState(
              icon: Icons.folder_open_rounded,
              title: 'No folders yet',
              subtitle: 'Organize your notes, checklists, and links by topic.',
              action: FilledButton.icon(
                onPressed: () => _showFolderDialog(context, ref),
                icon: const Icon(Icons.create_new_folder_outlined),
                label: const Text('Create Folder'),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.15,
              ),
              itemCount: folders.length,
              itemBuilder: (context, index) {
                final folder = folders[index];
                final color = Color(folder.colorValue);
                final count =
                    notes.where((n) => n.folderId == folder.id).length;
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => FolderDetailScreen(folder: folder),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  IconUtils.fromCodePoint(folder.iconCodePoint),
                                  color: color,
                                  size: 22,
                                ),
                              ),
                              const Spacer(),
                              PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert_rounded,
                                    size: 18),
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _showFolderDialog(context, ref,
                                        existing: folder);
                                  } else if (value == 'delete') {
                                    _confirmDeleteFolder(context, ref, folder);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                      value: 'edit', child: Text('Rename / Edit')),
                                  PopupMenuItem(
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
                          const Spacer(),
                          Text(
                            folder.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$count ${count == 1 ? 'note' : 'notes'}',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showFolderDialog(context, ref),
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('New Folder'),
      ),
    );
  }
}

class FolderDetailScreen extends ConsumerWidget {
  final FolderModel folder;

  const FolderDetailScreen({super.key, required this.folder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folderNotes = ref
        .watch(notesProvider)
        .where((n) => n.folderId == folder.id)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return Scaffold(
      appBar: AppBar(title: Text(folder.name)),
      body: folderNotes.isEmpty
          ? EmptyState(
              icon: Icons.folder_open_rounded,
              title: 'Folder is empty',
              subtitle: 'Add a note to "${folder.name}" to keep things organized.',
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
              itemCount: folderNotes.length,
              itemBuilder: (context, index) {
                final note = folderNotes[index];
                return NoteCard(
                  note: note,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => NoteEditorScreen(existingNote: note),
                    ),
                  ),
                  onEdit: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => NoteEditorScreen(existingNote: note),
                    ),
                  ),
                  onShare: () => ShareService.shareText(
                    note.toShareText(),
                    subject: note.title,
                  ),
                  onDelete: () =>
                      ref.read(notesProvider.notifier).delete(note.id),
                  onTogglePin: () =>
                      ref.read(notesProvider.notifier).togglePin(note),
                  onToggleFavorite: () =>
                      ref.read(notesProvider.notifier).toggleFavorite(note),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => NoteEditorScreen(
              initialType: NoteType.text,
              initialFolderId: folder.id,
            ),
          ),
        ),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}
