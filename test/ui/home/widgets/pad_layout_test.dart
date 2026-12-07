import 'package:flutter_test/flutter_test.dart';
import 'package:soundpad/ui/home/widgets/pad_layout.dart';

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
}
