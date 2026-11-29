import 'package:emotion_app/version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the label joins the id and the time', () {
    expect(buildLabel(id: 'a1b2c3d', time: '2026-11-29 14:05 UTC'), 'a1b2c3d \u00b7 2026-11-29 14:05 UTC');
  });

  test('without a time the label is the id alone', () {
    expect(buildLabel(id: 'dev', time: ''), 'dev');
  });

  test('a build without defines reports dev', () {
    expect(kBuildId, 'dev');
  });
}
