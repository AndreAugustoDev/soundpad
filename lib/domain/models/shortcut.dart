/// A key combination bound to a sound, named in the accelerator grammar of `nativeapi`, which registers it.
///
/// [ShortcutManager.isValidAccelerator] decides which key names exist, so no list of keys is kept here.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:nativeapi/nativeapi.dart' as native;

/// Keys that only modify others; pressing one alone records nothing.
final Set<LogicalKeyboardKey> _modifierKeys = {
  ...LogicalKeyboardKey.expandSynonyms({
    LogicalKeyboardKey.control,
    LogicalKeyboardKey.alt,
    LogicalKeyboardKey.shift,
    LogicalKeyboardKey.meta,
  }),
  LogicalKeyboardKey.capsLock,
  LogicalKeyboardKey.fn,
};

/// Keypad labels whose `nativeapi` name is not the label without spaces.
const Map<String, String> _keypadNames = {
  'Numpad Subtract': 'NumSub',
  'Numpad Multiply': 'NumMult',
  'Numpad Divide': 'NumDiv',
  'Numpad Decimal': 'NumDec',
};

/// Whether `nativeapi` knows [name] as a key, in any case (`A`, `1`, `F9`, `Num5`, `Up`, `Space`, `PageUp`, `=`).
bool isKeyName(String name) =>
    name.isNotEmpty && !name.contains('+') && native.ShortcutManager.instance.isValidAccelerator(name);

/// The name of [key] in `shortcuts.yml`, from Flutter's label of it: `Arrow Up` becomes `Up`, `Numpad 5`
/// becomes `Num5`, a letter is upper case. `null` when `nativeapi` has no name for it.
String? keyNameOf(LogicalKeyboardKey key) {
  if (_modifierKeys.contains(key)) return null;
  final label = key.keyLabel;
  final name = label == ' '
      ? 'Space'
      : _keypadNames[label] ?? label.replaceFirst('Arrow ', '').replaceFirst('Numpad ', 'Num').replaceAll(' ', '');
  final normalized = name.length == 1 ? name.toUpperCase() : name;
  return isKeyName(normalized) ? normalized : null;
}

/// Keys that hold no meaning in other apps, so a shortcut may use them alone: F1–F24 and the numeric keypad.
final RegExp _standaloneKeyName = RegExp(r'^(F\d+|Num(\d|Add|Sub|Mult|Div|Dec|Enter))$', caseSensitive: false);

/// A key combination: modifiers and one key named as `nativeapi` names it.
@immutable
final class Shortcut {
  /// Creates the combination of the key named [key] with the given modifiers.
  const Shortcut(this.key, {this.ctrl = false, this.alt = false, this.shift = false, this.meta = false});

  /// The name of the key pressed with the modifiers, such as `K` or `F9`; compared without regard to case.
  final String key;

  /// Whether Ctrl is held.
  final bool ctrl;

  /// Whether Alt (Option on macOS) is held.
  final bool alt;

  /// Whether Shift is held.
  final bool shift;

  /// Whether the Windows, Command or Super key is held.
  final bool meta;

  /// Reads a combination such as `Ctrl+Alt+K`, case-insensitively; `null` when it is not one.
  static Shortcut? parse(String text) {
    var ctrl = false, alt = false, shift = false, meta = false;
    var rest = text.trim();
    // Modifiers come first; what follows the last one is the key, which may itself be `+` or `-`.
    while (true) {
      if (rest.isEmpty) return null;
      final plus = rest.indexOf('+', 1);
      if (plus < 0) break;
      switch (rest.substring(0, plus).trim().toLowerCase()) {
        case 'ctrl' || 'control':
          ctrl = true;
        case 'alt' || 'option':
          alt = true;
        case 'shift':
          shift = true;
        case 'meta' || 'win' || 'cmd' || 'command' || 'super':
          meta = true;
        default:
          return null;
      }
      rest = rest.substring(plus + 1).trim();
    }
    final key = rest.length == 1 ? rest.toUpperCase() : rest;
    if (!isKeyName(key)) return null;
    return Shortcut(key, ctrl: ctrl, alt: alt, shift: shift, meta: meta);
  }

  /// The combination being pressed in [event], or `null` while only modifiers are down or the key has no name
  /// ([keyNameOf]).
  static Shortcut? fromKeyEvent(KeyEvent event, HardwareKeyboard keyboard) {
    if (event is! KeyDownEvent) return null;
    final key = keyNameOf(event.logicalKey);
    if (key == null) return null;
    return Shortcut(
      key,
      ctrl: keyboard.isControlPressed,
      alt: keyboard.isAltPressed,
      shift: keyboard.isShiftPressed,
      meta: keyboard.isMetaPressed,
    );
  }

  /// Whether a modifier is held.
  bool get hasModifier => ctrl || alt || shift || meta;

  /// Whether the combination can be taken system-wide: it has a modifier, or its key means nothing to other apps
  /// (F1–F24, the numeric keypad). A plain letter would stop typing everywhere.
  bool get isAllowed => hasModifier || _standaloneKeyName.hasMatch(key);

  /// The combination as written in `shortcuts.yml` and registered with `nativeapi`, such as `Ctrl+Alt+K`.
  String get text => _join('Meta', 'Alt');

  /// The combination as shown on [platform], naming the meta key as it is printed there.
  String label(TargetPlatform platform) => _join(metaKeyName(platform), platformIsApple ? 'Option' : 'Alt');

  String _join(String metaName, String altName) =>
      [if (ctrl) 'Ctrl', if (alt) altName, if (shift) 'Shift', if (meta) metaName, key].join('+');

  @override
  bool operator ==(Object other) =>
      other is Shortcut &&
      other.key.toLowerCase() == key.toLowerCase() &&
      other.ctrl == ctrl &&
      other.alt == alt &&
      other.shift == shift &&
      other.meta == meta;

  @override
  int get hashCode => Object.hash(key.toLowerCase(), ctrl, alt, shift, meta);

  @override
  String toString() => 'Shortcut($text)';
}

/// Whether Alt is called Option here.
bool get platformIsApple => defaultTargetPlatform == TargetPlatform.macOS;

/// What the meta key is printed as on [platform]: `Win`, `Cmd` or `Super`.
String metaKeyName(TargetPlatform platform) => switch (platform) {
  TargetPlatform.windows => 'Win',
  TargetPlatform.macOS || TargetPlatform.iOS => 'Cmd',
  _ => 'Super',
};
