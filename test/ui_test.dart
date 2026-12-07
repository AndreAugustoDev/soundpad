import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soundpad/src/ui.dart';

void main() {
  test('comfortable side is clamped', () {
    expect(comfortableSide(const []), minPadSide);
    expect(comfortableSide(const [10]), minPadSide);
    expect(comfortableSide(const [1000]), maxPadSide);
    expect(comfortableSide(const [100, 120]), 110 * 1.25 + 24);
  });

  test('covers decode just large enough to fill the pad', () {
    expect(coverDecodeSize(2000, 1000, 200), (width: 400, height: 200));
    expect(coverDecodeSize(1000, 3000, 300), (width: 300, height: 900));
    expect(coverDecodeSize(150, 100, 200), (width: 150, height: 100));
  });

  test('fitting fills the width with whole square columns', () {
    final fit = fitSquareToWidth(150, 800);
    expect(fit.columns, 5);
    expect(fit.columns * fit.side + (fit.columns - 1) * padSpacing, closeTo(800, 0.001));

    final narrow = fitSquareToWidth(150, 90);
    expect(narrow.columns, 1);
    expect(narrow.side, 90);
  });

  test('durations format as m:ss', () {
    expect(formatDuration(const Duration(seconds: 5)), '0:05');
    expect(formatDuration(const Duration(minutes: 12, seconds: 34)), '12:34');
    expect(formatPosition(const Duration(seconds: 61), const Duration(seconds: 125)), '1:01 / 2:05');
    expect(formatPosition(const Duration(seconds: 61), null), '1:01');
  });

  test('progress needs a known, non-zero length', () {
    expect(progressFraction(const Duration(seconds: 1), null), isNull);
    expect(progressFraction(const Duration(seconds: 1), Duration.zero), isNull);
    expect(progressFraction(const Duration(seconds: 1), const Duration(seconds: 4)), 0.25);
    expect(progressFraction(const Duration(seconds: 9), const Duration(seconds: 4)), 1);
  });

  test('pad colors are stable per name and theme', () {
    expect(stableHash('airhorn'), stableHash('airhorn'));
    expect(stableHash(''), 0x811c9dc5);
    expect(padColors('airhorn', Brightness.dark), padColors('airhorn', Brightness.dark));
    expect(padColors('airhorn', Brightness.dark).fill, isNot(padColors('airhorn', Brightness.light).fill));
  });
}
