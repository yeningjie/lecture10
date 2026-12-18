class Note {
  const Note({
    required this.id,
    required this.title,
    required this.body,
    required this.pinned,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String body;
  final bool pinned;
  final DateTime updatedAt;

  factory Note.fromMap(Map<String, Object?> map) {
    return Note(
      id: (map['id'] as int?) ?? 0,
      title: (map['title'] as String?) ?? '',
      body: (map['body'] as String?) ?? '',
      pinned: ((map['pinned'] as int?) ?? 0) == 1,
      updatedAt:
          DateTime.tryParse((map['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'pinned': pinned ? 1 : 0,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'pinned': pinned,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
