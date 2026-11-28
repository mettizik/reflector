// Теги контексту: що відбувалося (act), хто поруч (who), де (where).
//
// Як і в емоцій, id тегів стабільні назавжди. У базі записи посилаються на
// теги за id; підпис (label) можна міняти без впливу на історію.
// Власні теги користувача отримують id від 10001 і зберігаються в базі.

class Tag {
  const Tag(this.id, this.kind, this.label, {this.custom = false});

  final int id;

  /// 'act', 'who' або 'where' — стабільні ключі, не підписи.
  final String kind;
  final String label;
  final bool custom;
}

const List<String> kTagKinds = ['act', 'who', 'where'];

const Map<String, String> kKindTitles = {
  'act': 'Що відбувалося',
  'who': 'Хто поруч',
  'where': 'Де',
};

const int kFirstCustomTagId = 10001;

const List<Tag> kPresetTags = [
  Tag(1001, 'act', 'Їжа'),
  Tag(1002, 'act', 'Дорога'),
  Tag(1003, 'act', 'Спорт'),
  Tag(1004, 'act', 'Робота'),
  Tag(1005, 'act', 'Хобі'),
  Tag(1006, 'act', 'Відпочинок'),
  Tag(1007, 'act', 'Розмова'),
  Tag(1008, 'act', 'Побут'),
  Tag(1009, 'act', 'Новини'),
  Tag(1010, 'act', 'Телефон'),
  Tag(2001, 'who', 'Наодинці'),
  Tag(2002, 'who', 'Родина'),
  Tag(2003, 'who', 'Партнер(ка)'),
  Tag(2004, 'who', 'Друзі'),
  Tag(2005, 'who', 'Колеги'),
  Tag(2006, 'who', 'Тварина'),
  Tag(3001, 'where', 'Вдома'),
  Tag(3002, 'where', 'Надворі'),
  Tag(3003, 'where', 'На роботі'),
  Tag(3004, 'where', 'У дорозі'),
  Tag(3005, 'where', 'У гостях'),
  Tag(3006, 'where', 'У закладі'),
];
