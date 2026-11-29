import 'package:emotion_app/data/modules.dart';
import 'package:emotion_app/models/record.dart';
import 'package:emotion_app/services/catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults hold the built-in categories and attribute options', () {
    final c = Catalog(Catalog.defaults());
    expect(c.items(kCategoriesKey), kDefaultCategories);
    expect(c.items('act'), kAttrGroups.first.options);
  });

  test('add ignores empty and duplicate names regardless of case', () {
    final c = Catalog({'x': ['Дім']});
    expect(c.add('x', '  '), isNull);
    expect(c.add('x', 'дім'), isNull);
    expect(c.add('x', ' Сад '), 'Сад');
    expect(c.items('x'), ['Дім', 'Сад']);
  });

  test('rename refuses a name taken by another item but allows a case change', () {
    final c = Catalog({'x': ['Дім', 'Сад']});
    expect(c.rename('x', 'Дім', 'сад'), isFalse);
    expect(c.rename('x', 'Дім', 'ДІМ'), isTrue);
    expect(c.items('x'), ['ДІМ', 'Сад']);
  });

  test('remove and reset', () {
    final c = Catalog(Catalog.defaults());
    c.remove(kCategoriesKey, 'Робота');
    expect(c.items(kCategoriesKey), isNot(contains('Робота')));
    c.reset(kCategoriesKey);
    expect(c.items(kCategoriesKey), kDefaultCategories);
  });

  test('first load merges legacy categories, later loads use the stored lists', () async {
    final prefs = await SharedPreferences.getInstance();
    final first = Catalog.load(prefs, legacyCategories: ['Власна', 'робота']);
    expect(first.items(kCategoriesKey), [...kDefaultCategories, 'Власна']);
    first.remove(kCategoriesKey, 'Гроші');
    await first.save(prefs);
    final again = Catalog.load(prefs, legacyCategories: ['Інша']);
    expect(again.items(kCategoriesKey), isNot(contains('Гроші')));
    expect(again.items(kCategoriesKey), isNot(contains('Інша')));
  });

  test('relabel renames a category or an attribute value in a record', () {
    final r = Record(tags: ['Робота', 'Дім'], attrs: {'act': ['Їжа'], 'who': [], 'where': []});
    expect(r.relabel(kCategoriesKey, 'Робота', 'Праця'), isTrue);
    expect(r.tags, ['Праця', 'Дім']);
    expect(r.relabel('act', 'Їжа', 'Обід'), isTrue);
    expect(r.attrs['act'], ['Обід']);
    expect(r.relabel('act', 'Немає', 'x'), isFalse);
  });

  test('relabel into an existing value merges instead of duplicating', () {
    final r = Record(tags: ['А', 'Б']);
    r.relabel(kCategoriesKey, 'А', 'Б');
    expect(r.tags, ['Б']);
  });
}
