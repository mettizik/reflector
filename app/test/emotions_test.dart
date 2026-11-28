import 'dart:math' as math;

import 'package:emotion_app/data/emotions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('назви емоцій унікальні', () {
    final names = kEmotions.map((e) => e.name).toList();
    expect(names.toSet().length, names.length);
  });

  test('id емоцій унікальні, додатні й знаходяться за emotionById', () {
    final ids = kEmotions.map((e) => e.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final e in kEmotions) {
      expect(e.id, greaterThan(0));
      expect(emotionById(e.id), same(e));
    }
  });

  test('кола на карті не перекриваються', () {
    var minDist = double.infinity;
    for (var i = 0; i < kEmotions.length; i++) {
      for (var j = i + 1; j < kEmotions.length; j++) {
        final a = kEmotions[i];
        final b = kEmotions[j];
        minDist = math.min(minDist, math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2)));
      }
    }
    expect(minDist, greaterThanOrEqualTo(kDisc));
  });

  test('усі слова всередині світу', () {
    for (final e in kEmotions) {
      expect(e.x, inInclusiveRange(0, kWorld));
      expect(e.y, inInclusiveRange(0, kWorld));
    }
  });
}
