import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/share_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/note_model.dart';
import '../../data/repositories/app_providers.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/note_card.dart';
import '../notes/note_editor_screen.dart';

class HomeScreen extends ConsumerWidget {
  final VoidCallback onOpenSettings;

  const HomeScreen({super.key, required this.onOpenSettings});

  void _openEditor(
    BuildContext context, {
    NoteModel? note,
    NoteType initialType = NoteType.text,
    String? initialCategory,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          existingNote: note,
          initialType: initialType,
          initialCategory: initialCategory,
        ),
      ),
    );
  }

  void _showCreateSheet(BuildContext context, String selectedCategory) {
    final cat = selectedCategory == 'All' ? 'General' : selectedCategory;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Create new',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              _CreateOptionTile(
                icon: Icons.description_outlined,
                color: AppColors.primary,
                title: 'Text Note',
                subtitle: 'Capture thoughts, meeting notes, or drafts',
                onTap: () {
                  Navigator.pop(ctx);
                  _openEditor(context,
                      initialType: NoteType.text, initialCategory: cat);
                },
              ),
              const SizedBox(height: 8),
              _CreateOptionTile(
                icon: Icons.check_circle_outline_rounded,
                color: AppColors.mint,
                title: 'Checklist / To-do',
                subtitle: 'Track tasks with progress and completion states',
                onTap: () {
                  Navigator.pop(ctx);
                  _openEditor(context,
                      initialType: NoteType.checklist, initialCategory: cat);
                },
              ),
              const SizedBox(height: 8),
              _CreateOptionTile(
                icon: Icons.link_rounded,
                color: AppColors.skyBlue,
                title: 'Save URL / Link',
                subtitle: 'Bookmark websites with notes and quick open',
                onTap: () {
                  Navigator.pop(ctx);
                  _openEditor(context,
                      initialType: NoteType.url, initialCategory: cat);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    NoteModel note,
  ) async {
    final ok = await AppBottomSheet.confirm(
      context,
      title: 'Delete note?',
      message:
          'Delete "${note.title.isEmpty ? 'Untitled Note' : note.title}" permanently?',
    );
    if (ok) {
      await ref.read(notesProvider.notifier).delete(note.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final notes = ref.watch(notesProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final query = ref.watch(searchQueryProvider).trim().toLowerCase();
    final settings = ref.watch(settingsProvider);
    final sortOverride = ref.watch(sortOrderOverrideProvider);
    final sortOrder = sortOverride ?? settings.defaultSort;

    // Category counts
    final allCount = notes.length;
    final workCount = notes.where((n) => n.category == 'Work').length;
    final personalCount = notes.where((n) => n.category == 'Personal').length;
    final ideasCount = notes.where((n) => n.category == 'Ideas').length;

    // Filtered + sorted notes
    final filtered = notes.where((n) {
      final matchesCat =
          selectedCategory == 'All' || n.category == selectedCategory;
      final matchesQuery = query.isEmpty ||
          n.title.toLowerCase().contains(query) ||
          n.content.toLowerCase().contains(query) ||
          n.tags.any((t) => t.toLowerCase().contains(query));
      return matchesCat && matchesQuery;
    }).toList();

    filtered.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      switch (sortOrder) {
        case NoteSortOrder.oldest:
          return a.updatedAt.compareTo(b.updatedAt);
        case NoteSortOrder.alphabetical:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case NoteSortOrder.newest:
          return b.updatedAt.compareTo(a.updatedAt);
      }
    });

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppConstants.appName,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$allCount saved • ${AppConstants.appTagline}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Settings',
                      onPressed: onOpenSettings,
                      style: IconButton.styleFrom(
                        minimumSize: const Size(44, 44),
                      ),
                      icon: const Icon(Icons.settings_outlined, size: 20),
                    ),
                  ],
                ),
              ),
            ),

            // Search bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: TextField(
                  onChanged: (v) =>
                      ref.read(searchQueryProvider.notifier).state = v,
                  decoration: InputDecoration(
                    hintText: 'Search notes, tags, or ideas...',
                    isDense: true,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () =>
                                ref.read(searchQueryProvider.notifier).state =
                                    '',
                          ),
                  ),
                ),
              ),
            ),

            // Category shortcut cards (2x2)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.35,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _CategoryCard(
                      title: 'All Notes',
                      count: allCount,
                      icon: Icons.notes_rounded,
                      color: AppColors.primary,
                      softColor: isDark
                          ? AppColors.primary.withValues(alpha: 0.16)
                          : AppColors.primarySoft,
                      selected: selectedCategory == 'All',
                      onTap: () => ref
                          .read(selectedCategoryProvider.notifier)
                          .state = 'All',
                    ),
                    _CategoryCard(
                      title: 'Work',
                      count: workCount,
                      icon: Icons.work_outline_rounded,
                      color: AppColors.skyBlue,
                      softColor: isDark
                          ? AppColors.skyBlue.withValues(alpha: 0.16)
                          : AppColors.skyBlueSoft,
                      selected: selectedCategory == 'Work',
                      onTap: () => ref
                          .read(selectedCategoryProvider.notifier)
                          .state = 'Work',
                    ),
                    _CategoryCard(
                      title: 'Personal',
                      count: personalCount,
                      icon: Icons.person_outline_rounded,
                      color: AppColors.mint,
                      softColor: isDark
                          ? AppColors.mint.withValues(alpha: 0.16)
                          : AppColors.mintSoft,
                      selected: selectedCategory == 'Personal',
                      onTap: () => ref
                          .read(selectedCategoryProvider.notifier)
                          .state = 'Personal',
                    ),
                    _CategoryCard(
                      title: 'Ideas',
                      count: ideasCount,
                      icon: Icons.lightbulb_outline_rounded,
                      color: AppColors.lavender,
                      softColor: isDark
                          ? AppColors.lavender.withValues(alpha: 0.16)
                          : AppColors.lavenderSoft,
                      selected: selectedCategory == 'Ideas',
                      onTap: () => ref
                          .read(selectedCategoryProvider.notifier)
                          .state = 'Ideas',
                    ),
                  ],
                ),
              ),
            ),

            // Recent Notes header + sort button
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 12, 10),
                child: Row(
                  children: [
                    Text(
                      selectedCategory == 'All'
                          ? 'Recent Notes'
                          : '$selectedCategory Notes',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    const Spacer(),
                    PopupMenuButton<NoteSortOrder>(
                      tooltip: 'Sort notes',
                      icon: const Icon(Icons.sort_rounded, size: 20),
                      onSelected: (order) => ref
                          .read(sortOrderOverrideProvider.notifier)
                          .state = order,
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: NoteSortOrder.newest,
                          child: Text('Newest first'),
                        ),
                        PopupMenuItem(
                          value: NoteSortOrder.oldest,
                          child: Text('Oldest first'),
                        ),
                        PopupMenuItem(
                          value: NoteSortOrder.alphabetical,
                          child: Text('Alphabetical'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Notes list
            if (filtered.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.note_add_outlined,
                  title: 'No notes found',
                  subtitle: query.isEmpty
                      ? 'Tap the + button below to capture your first note.'
                      : 'Try a different search keyword.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverList.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final note = filtered[index];
                    return NoteCard(
                      note: note,
                      onTap: () => _openEditor(context, note: note),
                      onEdit: () => _openEditor(context, note: note),
                      onShare: () => ShareService.shareText(
                        note.toShareText(),
                        subject: note.title.isEmpty
                            ? AppConstants.appName
                            : note.title,
                      ),
                      onDelete: () => _confirmDelete(context, ref, note),
                      onTogglePin: () =>
                          ref.read(notesProvider.notifier).togglePin(note),
                      onToggleFavorite: () =>
                          ref.read(notesProvider.notifier).toggleFavorite(note),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateSheet(context, selectedCategory),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final Color softColor;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    required this.softColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: softColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? color : Colors.transparent,
              width: 1.6,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      '$count ${count == 1 ? 'note' : 'notes'}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: color,
                        fontWeight: FontWeight.w600,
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

class _CreateOptionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CreateOptionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      tileColor: color.withValues(alpha: 0.08),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12.5)),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
