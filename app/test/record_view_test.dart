import 'package:emotion_app/models/record.dart';
import 'package:emotion_app/services/record_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('viewSections lists only answered fields of filled modules', () {
    final r = Record(
      title: 'x',
      modules: {
        'cbt': {
          'main': {'detail': 'уточнення', 'thoughts': 'думка', 'beh': ' '},
        },
        'ego': {
          'self': {'state': 'Дорослий', 'note': ''},
        },
      },
    );
    final sections = viewSections(r);
    expect([for (final s in sections) s.module.key], ['ego', 'cbt']);
    final ego = sections[0].parts.single.entries.single;
    expect(ego.answer, 'Дорослий');
    expect(ego.hue, isNotNull);
    final cbt = sections[1].parts.single.entries;
    expect([for (final e in cbt) e.answer], ['уточнення', 'думка']);
  });

  test('viewSections is empty for a record without modules', () {
    expect(viewSections(Record()), isEmpty);
  });

  test('viewAttrs skips empty groups', () {
    final r = Record(attrs: {
      'act': ['Робота'],
      'who': [],
      'where': [],
    });
    expect([for (final (g, v) in viewAttrs(r)) '${g.key}:${v.join()}'], ['act:Робота']);
  });
}
