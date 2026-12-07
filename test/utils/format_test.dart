import 'package:flutter_test/flutter_test.dart';
import 'package:soundpad/utils/format.dart';

void main() {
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
}
