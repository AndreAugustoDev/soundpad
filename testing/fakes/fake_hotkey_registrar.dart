/// A [HotkeyRegistrar] that registers nothing with the system, for tests of the shortcut bindings.
library;

import 'package:flutter/foundation.dart';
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
