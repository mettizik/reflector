// Configuration of the situation modules and attribute groups.
//
// A module consists of parts; each part is a list of fields. Explanations live in
// placeholders and in the help popovers, not in headings.

import 'emotions.dart' show ShapeKind;

/// Transactional-analysis ego state with its explanation and colour hue.
class EgoState {
  const EgoState(this.name, this.hue, this.description);

  final String name;
  final double hue;
  final String description;
}

const List<EgoState> kEgoStates = [
  EgoState('Критичний батьківський', 25,
      'Оцінює, вимагає й картає: «треба», «мусиш», «як можна».'),
  EgoState('Турботливий батьківський', 150, 'Підтримує, піклується, захищає й заспокоює.'),
  EgoState('Дорослий', 250,
      'Тверезо оцінює факти й можливості тут і зараз, без тиску й драми.'),
  EgoState('Вільний дитячий', 60, 'Живі, спонтанні почуття й бажання: радість, цікавість, гра.'),
  EgoState('Адаптований дитячий', 300,
      'Підлаштовується, поступається або боїться осуду, щоб отримати прийняття.'),
  EgoState('Бунтівний дитячий', 350,
      'Опирається, протестує, діє на зло чи всупереч правилам.'),
];

EgoState? egoStateByName(String name) {
  for (final s in kEgoStates) {
    if (s.name == name) return s;
  }
  return null;
}

enum FieldType { options, text, line, emotion }

class FieldDef {
  const FieldDef(this.key, this.type, this.question, {this.hint});

  final String key;
  final FieldType type;
  final String question;
  final String? hint;
}

class PartDef {
  const PartDef(
    this.key,
    this.label,
    this.fields, {
    this.what,
    this.help,
    this.inSituation = true,
    this.inWork = false,
  });

  final String key;
  final String label;
  final List<FieldDef> fields;

  /// Name shown in the "add / change" button; null for the main part.
  final String? what;
  final String? help;

  /// Where the part is filled: in the situation, on the work screen, or in both.
  final bool inSituation;
  final bool inWork;
}

class ModuleDef {
  const ModuleDef({
    required this.key,
    required this.title,
    required this.description,
    required this.hue,
    required this.parts,
    this.short,
    this.help,
    this.tip = '',
    this.showSituation = false,
    this.workLabel,
    this.home = false,
    this.shape,
    this.blocks = const {},
  });

  final String key;
  final String title;
  final String? short;
  final String description;
  final double hue;
  final String? help;

  /// Short explanation shown by the "?" button of the module.
  final String tip;
  final bool showSituation;
  final List<PartDef> parts;

  /// Label of the module button on the work screen; defaults to [title].
  final String? workLabel;

  /// True when the module also has a button on the main screen that starts a note of its own.
  final bool home;

  /// Shape that, with [hue], makes the module recognisable; custom modules have one.
  final ShapeKind? shape;

  /// Built-in blocks added to a note started from the main-screen button (see `kTemplateBlocks`).
  final Set<String> blocks;

  String get buttonLabel => workLabel ?? title;

  List<PartDef> get situationParts => [for (final p in parts) if (p.inSituation) p];

  List<PartDef> get workParts => [for (final p in parts) if (p.inWork) p];
}

/// Hue of the emotions block (it is edited on its own screen, not by fields).
const double kEmotionHue = 350;

/// Hue of the details block (date, activity, people, place).
const double kDetailsHue = 200;

/// Keys of the built-in blocks a template can add (the module blocks use their module keys).
const String kBlockEmotions = 'emotions';
const String kBlockDetails = 'details';
const String kEmotionDescription = 'Що відчувалося у цій ситуації. До двох емоцій.';
const String kEmotionTip =
    'Що ти відчував(ла) у цій ситуації. Обери до двох слів на карті емоцій або додай власне.';
const String kSituationHint = 'Коротко опиши ситуацію, яку хочеться зафіксувати';
const String kSituationTip =
    'Опиши ситуацію своїми словами, як зручно. Категорії допомагають потім знайти запис. '
    'Позначку «повернутися пізніше» став, якщо хочеться розібрати ситуацію докладніше.';
const String kAttrsTip =
    'Час проставлено автоматично, його можна змінити. Решта допомагає згодом згадати контекст, але необов’язкова.';
const int kMaxEmotions = 2;

const List<ModuleDef> kModules = [
  ModuleDef(
    key: 'ego',
    title: 'Его-стан',
    description: 'Який внутрішній стан проявлявся: батьківський, дорослий чи дитячий',
    hue: 285,
    workLabel: 'Бажаний его-стан',
    tip: 'Его-стан — звичний спосіб думати, відчувати й поводитися, який вмикається в конкретний момент: '
        'батьківський, дорослий або дитячий. Можна позначити свій стан, стан іншої людини та бажаний.',
    help: 'Его-стан — звичний спосіб думати, відчувати й поводитися, який вмикається в '
        'конкретний момент. У транзакційному аналізі їх три групи: батьківський, дорослий і дитячий.',
    parts: [
      PartDef('self', 'Про себе', [
        FieldDef('state', FieldType.options, 'Який его-стан проявлявся в тобі?'),
        FieldDef('note', FieldType.text, 'У чому це проявлялося?',
            hint: 'Слова, тон, дії, відчуття в тілі.'),
      ]),
      PartDef('other', 'Про іншу людину', what: 'его-стан іншої людини', [
        FieldDef('who', FieldType.line, 'Про кого йдеться?',
            hint: 'Ім’я або роль: колега, мама, друг.'),
        FieldDef('state', FieldType.options, 'Який его-стан, на твою думку, був у цієї людини?'),
        FieldDef('note', FieldType.text, 'Чому так здалося й у чому це проявлялося?',
            hint: 'Слова, тон, поведінка, на що ти спирався в оцінці.'),
      ]),
      PartDef('wish', 'Бажаний его-стан', what: 'бажаний его-стан', inSituation: false, inWork: true,
          help: 'Бажаний его-стан — той, з якого хотілося б реагувати. '
              'Це орієнтир, а не оцінка того, що було.',
          [
            FieldDef('state', FieldType.options, 'У якому его-стані хотілося б бути?'),
            FieldDef('note', FieldType.text, 'Як це виглядало б?',
                hint: 'Що б ти казав(ла) і робив(ла) інакше.'),
          ]),
    ],
  ),
  ModuleDef(
    key: 'cbt',
    title: 'Ланцюжок КПТ',
    short: 'КПТ',
    description: 'Як ситуація, думки, емоція й поведінка пов’язані між собою',
    hue: 195,
    tip: 'Ланцюжок із ланок: ситуація, думки, емоція й поведінка. Запиши, що проносилося в голові, '
        'що ти відчув(ла) і що було далі.',
    showSituation: true,
    parts: [
      PartDef('main', 'Ланцюжок', inWork: true, [
        FieldDef('thoughts', FieldType.text, 'Які думки з’явилися в той момент?',
            hint: 'Що проносилося в голові, навіть якщо це здається неважливим.'),
        FieldDef('emo', FieldType.emotion, 'Яку емоцію це викликало?',
            hint: 'Або опиши емоцію своїми словами.'),
        FieldDef('beh', FieldType.text, 'Що було далі?',
            hint: 'Що зроблено або не зроблено після цього.'),
      ]),
    ],
  ),
];

/// Modules built from the user's templates; filled by `Templates`.
final List<ModuleDef> kCustomModules = [];

/// Built-in modules followed by the custom ones.
List<ModuleDef> get allModules => [...kModules, ...kCustomModules];

ModuleDef moduleByKey(String key) => allModules.firstWhere((m) => m.key == key);

/// Expandable group of attribute chips on the details screen.
class AttrGroup {
  const AttrGroup(this.key, this.title, this.hue, this.options);

  final String key;
  final String title;
  final double hue;
  final List<String> options;
}

const List<AttrGroup> kAttrGroups = [
  AttrGroup('act', 'Активність', 150, ['Робота', 'Дорога', 'Їжа', 'Хобі', 'Відпочинок']),
  AttrGroup('who', 'Люди', 45, ['Наодинці', 'Родина', 'Партнер(ка)', 'Друзі', 'Колеги']),
  AttrGroup('where', 'Місце', 235, ['Вдома', 'На роботі', 'Надворі', 'У дорозі', 'У гостях']),
];

/// Key of the category list in the editable catalog (attribute groups use their own keys).
const String kCategoriesKey = 'categories';

/// Categories offered before the user has changed them.
const List<String> kDefaultCategories = [
  'Робота', 'Родина', 'Друзі', 'Стосунки', 'Здоров’я', 'Навчання', 'Дім', 'Гроші',
];

const double kWhereHue = 235;
const double kWorkHue = 70;

/// Hues available for categories (the olive range is left out on purpose).
const List<double> kTagHues = [10, 30, 150, 170, 190, 215, 240, 265, 290, 315, 335, 355];

/// Stable colour for a user-defined category: a hash of the name picks the hue.
double tagHue(String name) {
  var x = 0;
  for (final c in name.codeUnits) {
    x = (x * 31 + c) & 0xFFFFFFFF;
  }
  return kTagHues[x % kTagHues.length];
}
