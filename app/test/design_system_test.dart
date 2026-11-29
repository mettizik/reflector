import 'package:emotion_app/data/emotions.dart';
import 'package:emotion_app/theme.dart';
import 'package:emotion_app/widgets/buttons.dart';
import 'package:emotion_app/widgets/chips.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child, Brightness b) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(b),
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

Future<double> _chipHeight(WidgetTester tester, Widget child, Brightness b) async {
  await _pump(tester, child, b);
  return tester.getSize(find.byType(ChipFrame)).height;
}

void main() {
  for (final b in Brightness.values) {
    group('in ${b.name} theme', () {
      testWidgets('regular chips share one height', (tester) async {
        final heights = [
          await _chipHeight(tester, AddPill(label: '+ Категорія', onTap: () {}), b),
          await _chipHeight(tester, PillChip(label: 'Робота', onTap: () {}), b),
          await _chipHeight(tester, PillChip(label: 'Робота', hue: 30, on: true, onTap: () {}), b),
          await _chipHeight(tester, const TagPill(name: 'Робота', hue: 30), b),
          await _chipHeight(tester, TagPill(name: 'Робота', hue: 30, onRemove: () {}), b),
        ];
        expect(heights.toSet(), {Dim.chipH});
      });

      testWidgets('large chips share one height', (tester) async {
        final emotion = allEmotions().first;
        final heights = [
          await _chipHeight(tester, AddPill(size: ChipSize.large, label: '+ Емоція', onTap: () {}), b),
          await _chipHeight(tester, EmotionPill(size: ChipSize.large, emotion: emotion, onRemove: () {}), b),
        ];
        expect(heights.toSet(), {Dim.chipLargeH});
      });

      testWidgets('a disabled button looks different and ignores taps', (tester) async {
        var taps = 0;
        Color labelColor(String label) =>
            tester.widget<Text>(find.text(label)).style!.color!;
        await _pump(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryButton(label: 'on', onTap: () => taps++),
              const PrimaryButton(label: 'off', onTap: null),
              const GhostButton(label: 'ghost', onTap: null),
            ],
          ),
          b,
        );
        final t = Tokens.of(tester.element(find.byType(PrimaryButton).first));
        expect(labelColor('on'), t.ink);
        expect(labelColor('off'), isNot(t.ink));
        expect(labelColor('off').a, lessThan(1));
        expect(labelColor('ghost'), isNot(t.accent));
        await tester.tap(find.text('off'));
        await tester.tap(find.text('on'));
        expect(taps, 1);
      });

      testWidgets('buttons keep their heights', (tester) async {
        await _pump(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryButton(label: 'A', onTap: () {}),
              SecondaryButton(label: 'B', onTap: () {}),
              GhostButton(label: 'C', onTap: () {}),
            ],
          ),
          b,
        );
        expect(tester.getSize(find.byType(PrimaryButton)).height, Dim.buttonH);
        expect(tester.getSize(find.byType(SecondaryButton)).height, Dim.buttonH);
        expect(tester.getSize(find.byType(GhostButton)).height, Dim.buttonSmallH);
        expect(Dim.buttonSmallH, Dim.chipH);
      });
    });
  }
}
