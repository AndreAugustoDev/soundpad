import 'package:flutter_test/flutter_test.dart';
import 'package:soundpad/domain/models/names.dart';

void main() {
  test('names sort as people read them and fold for search', () {
    final names = ['b', 'CAVALO', 'sound 10', 'a-cabeça', 'Água', 'sound 2', 'abacaxi', 'sound 02'];
    expect(names..sort(compareNames), [
      'a-cabeça',
      'abacaxi',
      'Água',
      'b',
      'CAVALO',
      'sound 02',
      'sound 2',
      'sound 10',
    ]);
    expect(compareNames('a', 'A'), isNot(0));
    expect(compareNames('take 007', 'take 7'), lessThan(0));
    expect(compareNames('take 0', 'take 00'), lessThan(0));
    expect(compareNames('take 009', 'take 10'), lessThan(0));
    expect(compareNames('take 12', 'take 9'), greaterThan(0));
    expect(foldName('Ação É ÜBER'), 'acao e uber');
  });

  test('accepts ordinary names and refuses what Windows cannot store', () {
    for (final name in ['airhorn', 'Sad Trombone (remix)', 'é ação', '.hidden', 'con-cert']) {
      expect(isValidSoundName(name), isTrue, reason: name);
    }
    for (final name in [
      '',
      '   ',
      'a/b',
      r'a\b',
      'what?',
      'a:b',
      'a*',
      '"q"',
      '<x>',
      'a|b',
      'tab\there',
      'end.',
      'end ',
    ]) {
      expect(isValidSoundName(name), isFalse, reason: name);
    }
    expect(isValidSoundName('CON'), isFalse);
    expect(isValidSoundName('lpt1'), isFalse);
    expect(isValidSoundName('x' * 201), isFalse);
  });
}
