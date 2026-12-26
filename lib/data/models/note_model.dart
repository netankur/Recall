enum NoteType { text, checklist, url }

enum NoteSortOrder { newest, oldest, alphabetical }

class ChecklistItem {
  final String id;
  final String text;
  final bool isCompleted;

  const ChecklistItem({
    required this.id,
    required this.text,
    this.isCompleted = false,
  });

  ChecklistItem copyWith({
    String? id,
    String? text,
    bool? isCompleted,
  }) {
    return ChecklistItem(
      id: id ?? this.id,
      text: text ?? this.text,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'text': text,
        'isCompleted': isCompleted,
      };

  factory ChecklistItem.fromMap(Map<String, dynamic> map) => ChecklistItem(
        id: map['id'] as String? ?? '',
        text: map['text'] as String? ?? '',
        isCompleted: map['isCompleted'] as bool? ?? false,
      );
}

class NoteModel {
  final String id;
  final String title;
  final String content;
  final NoteType type;
  final String category; // 'Work', 'Personal', 'Ideas', 'General'
  final String? folderId;
  final List<String> tags;
  final List<ChecklistItem> checklist;
  final String? url;
  final bool isPinned;
  final bool isFavorite;
  final bool isLocked;
  final DateTime createdAt;
  final DateTime updatedAt;

  const NoteModel({
    required this.id,
    required this.title,
    this.content = '',
    this.type = NoteType.text,
    this.category = 'General',
    this.folderId,
    this.tags = const [],
    this.checklist = const [],
    this.url,
    this.isPinned = false,
    this.isFavorite = false,
    this.isLocked = false,
    required this.createdAt,
    required this.updatedAt,
  });

  int get completedChecklistCount =>
      checklist.where((item) => item.isCompleted).length;

  double get checklistProgress =>
      checklist.isEmpty ? 0 : completedChecklistCount / checklist.length;

  String get previewText {
    if (type == NoteType.checklist) {
      if (checklist.isEmpty) return 'No items yet';
      final done = completedChecklistCount;
      final total = checklist.length;
      final first = checklist.first.text;
      return '$done/$total completed • $first';
    }
    if (type == NoteType.url) {
      if (content.trim().isNotEmpty) return content.trim();
      return url ?? '';
    }
    return content.trim().isEmpty ? 'No additional content' : content.trim();
  }

  String toShareText() {
    final buffer = StringBuffer();
    if (title.trim().isNotEmpty) {
      buffer.writeln(title.trim());
      buffer.writeln();
    }
    if (type == NoteType.checklist) {
      for (final item in checklist) {
        buffer.writeln('${item.isCompleted ? '[x]' : '[ ]'} ${item.text}');
      }
    } else if (type == NoteType.url) {
      if (content.trim().isNotEmpty) {
        buffer.writeln(content.trim());
        buffer.writeln();
      }
      if (url != null && url!.isNotEmpty) {
        buffer.writeln(url);
      }
    } else {
      buffer.writeln(content.trim());
    }
    return buffer.toString().trim();
  }

  NoteModel copyWith({
    String? id,
    String? title,
    String? content,
    NoteType? type,
    String? category,
    String? folderId,
    bool clearFolderId = false,
    List<String>? tags,
    List<ChecklistItem>? checklist,
    String? url,
    bool? isPinned,
    bool? isFavorite,
    bool? isLocked,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return NoteModel(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      type: type ?? this.type,
      category: category ?? this.category,
      folderId: clearFolderId ? null : (folderId ?? this.folderId),
      tags: tags ?? this.tags,
      checklist: checklist ?? this.checklist,
      url: url ?? this.url,
      isPinned: isPinned ?? this.isPinned,
      isFavorite: isFavorite ?? this.isFavorite,
      isLocked: isLocked ?? this.isLocked,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'content': content,
        'type': type.name,
        'category': category,
        'folderId': folderId,
        'tags': tags,
        'checklist': checklist.map((e) => e.toMap()).toList(),
        'url': url,
        'isPinned': isPinned,
        'isFavorite': isFavorite,
        'isLocked': isLocked,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    final typeName = map['type'] as String? ?? 'text';
    final type = NoteType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => NoteType.text,
    );
    final rawChecklist = map['checklist'] as List<dynamic>? ?? const [];
    final rawTags = map['tags'] as List<dynamic>? ?? const [];

    return NoteModel(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      content: map['content'] as String? ?? '',
      type: type,
      category: map['category'] as String? ?? 'General',
      folderId: map['folderId'] as String?,
      tags: rawTags.map((e) => e.toString()).toList(),
      checklist: rawChecklist
          .map((e) => ChecklistItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      url: map['url'] as String?,
      isPinned: map['isPinned'] as bool? ?? false,
      isFavorite: map['isFavorite'] as bool? ?? false,
      isLocked: map['isLocked'] as bool? ?? false,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
