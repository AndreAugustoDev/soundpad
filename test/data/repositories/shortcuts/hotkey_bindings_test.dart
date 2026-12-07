import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:soundpad/data/repositories/shortcuts/hotkey_bindings.dart';
import 'package:soundpad/data/repositories/shortcuts/shortcuts_file.dart';
import 'package:soundpad/data/services/hotkeys/system_hotkeys.dart';
import 'package:soundpad/domain/models/shortcut.dart';

/// Records what is registered and refuses the shortcuts in [taken].
class FakeRegistrar implements HotkeyRegistrar {
  final Map<String, (Shortcut, VoidCallback)> registered = {};
  final Set<Shortcut> taken = {};

  /// Shortcuts whose registration fails with an unexpected error, as a native failure would.
  final Set<Shortcut> broken = {};

  @override
  Future<void> register(String id, Shortcut shortcut, VoidCallback onPressed) async {
    if (taken.contains(shortcut)) throw const HotkeyUnavailableException('in use');
    if (broken.contains(shortcut)) throw StateError('native failure');
    registered[id] = (shortcut, onPressed);
  }

  @override
  Future<void> unregisterAll() async => registered.clear();
}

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

  test('the file round-trips and skips what it cannot read', () {
    final bindings = {
      'memes/a: b #1.mp3': ctrlAltK,
      'memes/horn.mp3': const Shortcut('F6'),
      r'odd #"x"/quo"te\.wav': const Shortcut('F5'),
      'bell.mp3': const Shortcut('F1', ctrl: true),
    };
    final written = writeShortcutsFile(bindings);
    expect(written, startsWith('#'));
    expect(written, contains('\n"bell.mp3": Ctrl+F1\n"memes":\n'));
    expect(written, contains('"memes":\n  "a: b #1.mp3": Ctrl+Alt+K\n  "horn.mp3": F6\n'));
    expect(parseShortcutsFile(written), bindings);

    final invalid = <String>[];
    final parsed = parseShortcutsFile(
      'tab:\n  a.mp3: Ctrl+Q\n  b.mp3: Ctrl+Nope\n  c.mp3: 3\nflat.mp3: F1\nbad.mp3: Ctrl+Nope\n',
      onInvalid: invalid.add,
    );
    expect(parsed, {'tab/a.mp3': const Shortcut('Q', ctrl: true), 'flat.mp3': const Shortcut('F1')});
    expect(invalid, hasLength(3));
    expect(parseShortcutsFile(''), isEmpty);
    expect(parseShortcutsFile('[a, b]', onInvalid: invalid.add), isEmpty);
    expect(parseShortcutsFile('a: [', onInvalid: invalid.add), isEmpty);
  });

  group('HotkeyBindings', () {
    late Directory library;
    late FakeRegistrar registrar;
    late List<String> pressed;
    late HotkeyBindings bindings;

    setUp(() async {
      library = await Directory.systemTemp.createTemp('soundpad_hotkeys_test_');
      registrar = FakeRegistrar();
      pressed = [];
      bindings = HotkeyBindings(library: library.path, registrar: registrar, onPressed: pressed.add);
    });
    tearDown(() => library.delete(recursive: true));

    String sound(String relative) => p.joinAll([library.path, ...relative.split('/')]);
    File file() => File(p.join(library.path, shortcutsFileName));

    test('binds, moves a taken shortcut, renames and unbinds, saving each time', () async {
      await bindings.bind(sound('memes/horn.mp3'), ctrlAltK);
      expect(bindings.shortcutOf(sound('memes/HORN.mp3')), ctrlAltK);
      expect(parseShortcutsFile(await file().readAsString()), {'memes/horn.mp3': ctrlAltK});
      registrar.registered.values.single.$2();
      expect(pressed, ['memes/horn.mp3']);

      await bindings.bind(sound('memes/bell.mp3'), ctrlAltK);
      expect(bindings.bindings, {'memes/bell.mp3': ctrlAltK});

      await bindings.move(sound('memes/bell.mp3'), sound('memes/gong.mp3'));
      expect(bindings.ownerOf(ctrlAltK), 'memes/gong.mp3');

      await bindings.bind(sound('memes/gong.mp3'), null);
      expect(bindings.bindings, isEmpty);
      expect(registrar.registered, isEmpty);
      expect(parseShortcutsFile(await file().readAsString()), isEmpty);
    });

    test('keeps the sounds placed directly in the library at the top level', () async {
      await bindings.bind(sound('bell.mp3'), ctrlAltK);
      expect(bindings.bindings, {'bell.mp3': ctrlAltK});
      expect(await file().readAsString(), contains('\n"bell.mp3": Ctrl+Alt+K\n'));
      await bindings.move(sound('bell.mp3'), sound('memes/bell.mp3'));
      expect(bindings.bindings, {'memes/bell.mp3': ctrlAltK});
    });

    test('picks up edits by hand and reports refused shortcuts', () async {
      registrar.taken.add(const Shortcut('F1'));
      await file().writeAsString('memes:\n  a.mp3: F1\n  b.mp3: F2\n');
      await bindings.reload();
      expect(bindings.bindings.keys, ['memes/a.mp3', 'memes/b.mp3']);
      expect(bindings.failures.keys, ['memes/a.mp3']);
      expect(registrar.registered.values.map((r) => r.$1), [const Shortcut('F2')]);

      await file().delete();
      await bindings.reload();
      expect(bindings.bindings, isEmpty);
      expect(bindings.failures, isEmpty);
    });

    test('an unexpected registration error fails one shortcut and later passes still run', () async {
      registrar.broken.add(const Shortcut('F1'));
      await bindings.bind(sound('memes/a.mp3'), const Shortcut('F1'));
      await bindings.bind(sound('memes/b.mp3'), const Shortcut('F2'));
      expect(bindings.failures.keys, ['memes/a.mp3']);
      expect(registrar.registered.values.map((r) => r.$1), [const Shortcut('F2')]);

      registrar.broken.clear();
      await bindings.bind(sound('memes/c.mp3'), const Shortcut('F3'));
      expect(bindings.failures, isEmpty);
      expect(registrar.registered, hasLength(3));
    });

    test('registers each shortcut under its library path', () async {
      await bindings.bind(sound('memes/horn.mp3'), ctrlAltK);
      expect(registrar.registered.keys, ['memes/horn.mp3']);
    });

    test('a pass still queued when disposed registers nothing', () async {
      final bound = bindings.bind(sound('memes/horn.mp3'), ctrlAltK);
      bindings.dispose();
      await bound;
      await pumpEventQueue();
      expect(registrar.registered, isEmpty);
    });

    test('switching libraries releases the old shortcuts and reads the new file', () async {
      await bindings.bind(sound('memes/horn.mp3'), ctrlAltK);
      final other = await Directory.systemTemp.createTemp('soundpad_hotkeys_other_');
      addTearDown(() => other.delete(recursive: true));

      await bindings.switchLibrary(other.path);
      expect(bindings.library, other.path);
      expect(bindings.bindings, isEmpty);
      expect(registrar.registered, isEmpty);

      await File(p.join(other.path, shortcutsFileName)).writeAsString('bell.mp3: Ctrl+Alt+K\n');
      await bindings.reload();
      expect(bindings.bindings, {'bell.mp3': ctrlAltK});
      expect(registrar.registered.keys, ['bell.mp3']);
    });

    test('pausing turns every shortcut off until resumed', () async {
      await bindings.bind(sound('memes/horn.mp3'), ctrlAltK);
      await bindings.pause();
      expect(registrar.registered, isEmpty);
      await bindings.resume();
      expect(registrar.registered, hasLength(1));
    });
  });
}
