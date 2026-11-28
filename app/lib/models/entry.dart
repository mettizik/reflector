/// Емоція в записі: стабільний id слова + значення осей на момент запису.
/// Значення зберігаються окремо, тож подальші правки словника не змінюють історію.
class EmotionPick {
  const EmotionPick({required this.emotionId, required this.v, required this.e});

  final int emotionId;

  /// Приємність, від -1 до 1.
  final double v;

  /// Енергія, від -1 до 1.
  final double e;
}

/// Один запис: емоції, час, теги контексту (за id) і нотатка.
class Entry {
  Entry({
    this.id,
    required this.ts,
    required this.picks,
    required this.tagIds,
    required this.note,
  });

  final int? id;
  final DateTime ts;
  final List<EmotionPick> picks;
  final List<int> tagIds;
  final String note;

  /// Значення запису: середнє за обраними емоціями (для пари це середина між ними).
  double get v => picks.isEmpty
      ? 0
      : picks.map((p) => p.v).reduce((a, b) => a + b) / picks.length;

  double get e => picks.isEmpty
      ? 0
      : picks.map((p) => p.e).reduce((a, b) => a + b) / picks.length;
}
