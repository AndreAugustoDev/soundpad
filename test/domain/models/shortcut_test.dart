import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundpad/domain/models/shortcut.dart';

void main() {
  const ctrlAltK = Shortcut('K', ctrl: true, alt: true);

  test('reads and writes combinations', () {
    expect(Shortcut.parse('Ctrl+Alt+K'), ctrlAltK);
    expect(Shortcut.parse(' alt + control + k '), ctrlAltK);
    expect(Shortcut.parse('Ctrl+Alt+k')?.text, 'Ctrl+Alt+K');
    expect(Shortcut.parse('Win+Shift+F9'), const Shortcut('F9', shift: true, meta: true));
    expect(Shortcut.parse('num5'), const Shortcut('Num5'));
    expect(Shortcut.parse('Ctrl++'), isNull);
    expect(Shortcut.parse('Ctrl+-'), const Shortcut('-', ctrl: true));
    expect(Shortcut.parse('Ctrl+PageUp'), const Shortcut('pageup', ctrl: true));
    expect(Shortcut.parse('Ctrl+1'), const Shortcut('1', ctrl: true));
    for (final text in ['', 'Ctrl+', 'Ctrl', 'Hyper+K', 'Ctrl+Nope', 'K+Ctrl', 'Ctrl+ArrowUp']) {
      expect(Shortcut.parse(text), isNull, reason: text);
    }

    expect(ctrlAltK.text, 'Ctrl+Alt+K');
    expect(const Shortcut('Space', meta: true).text, 'Meta+Space');
    expect(const Shortcut('Space', meta: true).label(TargetPlatform.windows), 'Win+Space');
  });

  test('names keys as nativeapi does', () {
    expect(keyNameOf(LogicalKeyboardKey.keyA), 'A');
    expect(keyNameOf(LogicalKeyboardKey.digit1), '1');
    expect(keyNameOf(LogicalKeyboardKey.f13), 'F13');
    expect(keyNameOf(LogicalKeyboardKey.space), 'Space');
    expect(keyNameOf(LogicalKeyboardKey.arrowUp), 'Up');
    expect(keyNameOf(LogicalKeyboardKey.pageDown), 'PageDown');
    expect(keyNameOf(LogicalKeyboardKey.numpad5), 'Num5');
    expect(keyNameOf(LogicalKeyboardKey.numpadAdd), 'NumAdd');
    expect(keyNameOf(LogicalKeyboardKey.numpadSubtract), 'NumSub');
    expect(keyNameOf(LogicalKeyboardKey.numpadDecimal), 'NumDec');
    expect(keyNameOf(LogicalKeyboardKey.minus), '-');
    expect(keyNameOf(LogicalKeyboardKey.escape), 'Escape');
    expect(keyNameOf(LogicalKeyboardKey.shiftLeft), isNull);
    expect(keyNameOf(LogicalKeyboardKey.controlRight), isNull);
  });

  test('only keys that mean nothing elsewhere go without a modifier', () {
    expect(const Shortcut('A').isAllowed, isFalse);
    expect(const Shortcut('Space').isAllowed, isFalse);
    expect(const Shortcut('A', shift: true).isAllowed, isTrue);
    expect(const Shortcut('F13').isAllowed, isTrue);
    expect(const Shortcut('Num0').isAllowed, isTrue);
    expect(const Shortcut('NumEnter').isAllowed, isTrue);
    expect(const Shortcut('Up').isAllowed, isFalse);
  });
}
