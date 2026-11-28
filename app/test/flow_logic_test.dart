import 'package:emotion_app/data/custom_emotions.dart';
import 'package:emotion_app/data/emotions.dart';
import 'package:emotion_app/data/modules.dart';
import 'package:emotion_app/models/record.dart';
import 'package:emotion_app/services/module_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cleanRecordModules drops empty values and empty modules', () {
    final r = Record(modules: {
      'ego': {
        'self': {'state': 'Дорослий', 'note': '  '},
        'other': {'who': ''},
      },
      'cbt': {
        'main': {'thoughts': ''},
      },
    });
    cleanRecordModules(r);
    expect(r.modules.keys, ['ego']);
    expect(r.modules['ego']!['self'], {'state': 'Дорослий'});
    expect(r.modules['ego']!.containsKey('other'), isFalse);
  });

  test('moduleSummary prefers the state and skips the detail field', () {
    final ego = moduleByKey('ego');
    expect(
      moduleSummary(ego, {
        'self': {'state': 'Дорослий', 'note': 'x'},
      }),
      'Дорослий',
    );
    final cbt = moduleByKey('cbt');
    expect(
      moduleSummary(cbt, {
        'main': {'detail': 'уточнення', 'thoughts': 'думка'},
      }),
      'думка',
    );
  });

  test('custom emotion spot stays in its quadrant and is deterministic', () {
    for (final (vs, es) in [(1, 1), (-1, 1), (-1, -1), (1, -1)]) {
      final (v, e) = CustomEmotions.spot('своя', vs, es);
      expect(v.sign, vs.toDouble());
      expect(e.sign, es.toDouble());
      expect(v.abs(), inInclusiveRange(0.25, 0.8));
      expect(e.abs(), inInclusiveRange(0.25, 0.8));
      expect(CustomEmotions.spot('своя', vs, es), (v, e));
    }
  });

  test('custom emotion is placed clear of existing words and inside the world', () {
    final (v, e) = CustomEmotions.spot('нова', 1, 1);
    final p = CustomEmotions.place(v, e, kEmotions);
    for (final o in kEmotions) {
      final d = (p - Offset(o.x, o.y)).distance;
      expect(d, greaterThanOrEqualTo(120));
    }
    expect(p.dx, inInclusiveRange(0, kWorld));
    expect(p.dy, inInclusiveRange(0, kWorld));
  });
}
