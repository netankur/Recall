class ReminderModel {
  final String id;
  final int notificationId;
  final String title;
  final String description;
  final DateTime dateTime;
  final String? linkedNoteId;
  final bool notificationEnabled;
  final bool isCompleted;

  const ReminderModel({
    required this.id,
    required this.notificationId,
    required this.title,
    this.description = '',
    required this.dateTime,
    this.linkedNoteId,
    this.notificationEnabled = true,
    this.isCompleted = false,
  });

  ReminderModel copyWith({
    String? id,
    int? notificationId,
    String? title,
    String? description,
    DateTime? dateTime,
    String? linkedNoteId,
    bool clearLinkedNoteId = false,
    bool? notificationEnabled,
    bool? isCompleted,
  }) {
    return ReminderModel(
      id: id ?? this.id,
      notificationId: notificationId ?? this.notificationId,
      title: title ?? this.title,
      description: description ?? this.description,
      dateTime: dateTime ?? this.dateTime,
      linkedNoteId:
          clearLinkedNoteId ? null : (linkedNoteId ?? this.linkedNoteId),
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'notificationId': notificationId,
        'title': title,
        'description': description,
        'dateTime': dateTime.toIso8601String(),
        'linkedNoteId': linkedNoteId,
        'notificationEnabled': notificationEnabled,
        'isCompleted': isCompleted,
      };

  factory ReminderModel.fromMap(Map<String, dynamic> map) => ReminderModel(
        id: map['id'] as String? ?? '',
        notificationId: map['notificationId'] as int? ??
            DateTime.now().millisecondsSinceEpoch.remainder(1000000),
        title: map['title'] as String? ?? 'Reminder',
        description: map['description'] as String? ?? '',
        dateTime: DateTime.tryParse(map['dateTime'] as String? ?? '') ??
            DateTime.now(),
        linkedNoteId: map['linkedNoteId'] as String?,
        notificationEnabled: map['notificationEnabled'] as bool? ?? true,
        isCompleted: map['isCompleted'] as bool? ?? false,
      );
}
