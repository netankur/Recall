class FolderModel {
  final String id;
  final String name;
  final int colorValue;
  final int iconCodePoint;
  final DateTime createdAt;

  const FolderModel({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconCodePoint,
    required this.createdAt,
  });

  FolderModel copyWith({
    String? id,
    String? name,
    int? colorValue,
    int? iconCodePoint,
    DateTime? createdAt,
  }) {
    return FolderModel(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'colorValue': colorValue,
        'iconCodePoint': iconCodePoint,
        'createdAt': createdAt.toIso8601String(),
      };

  factory FolderModel.fromMap(Map<String, dynamic> map) => FolderModel(
        id: map['id'] as String? ?? '',
        name: map['name'] as String? ?? 'Folder',
        colorValue: map['colorValue'] as int? ?? 0xFF6B73FF,
        iconCodePoint: map['iconCodePoint'] as int? ?? 0xe2c7,
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
