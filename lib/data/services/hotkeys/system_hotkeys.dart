/// Registering keyboard shortcuts with the operating system, so they fire whichever app has the focus.
///
/// [SystemHotkeys] goes through `nativeapi`, whose [native.ShortcutManager.isValidAccelerator] decides which key
/// names exist; [NoHotkeys] stands in for it in tests.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:nativeapi/nativeapi.dart' as native;

import '../../../domain/models/shortcut.dart';

final Logger _log = Logger('hotkeys');

/// Registers shortcuts with the operating system, so they fire whichever app has the focus.
abstract interface class HotkeyRegistrar {
  /// Registers [shortcut] under [id], the sound's library path, calling [onPressed] each time it is pressed.
  ///
  /// Throws a [HotkeyUnavailableException] when the system refuses it, for instance because another app owns it.
  Future<void> register(String id, Shortcut shortcut, VoidCallback onPressed);

  /// Removes every shortcut registered through this registrar.
  Future<void> unregisterAll();
}

/// The system refused a shortcut, with its [detail].
final class HotkeyUnavailableException implements Exception {
  /// Creates the exception described by [detail].
  const HotkeyUnavailableException(this.detail);

  /// The cause, from the system.
  final String detail;

  @override
  String toString() => 'HotkeyUnavailableException($detail)';
}

/// [HotkeyRegistrar] on `nativeapi`'s [native.ShortcutManager]: system-wide shortcuts on Windows, macOS and Linux
/// (X11, or the GlobalShortcuts portal on Wayland).
///
/// Registration goes through [native.ShortcutManager.requestRegistration], whose outcome and key presses arrive as
/// events on this isolate: the native callback may run on another thread.
final class SystemHotkeys implements HotkeyRegistrar {
  SystemHotkeys._(this._manager);

  /// Prefix of the registration keys, which name the app's registrations in the process-wide native manager.
  static const String _owner = 'soundpad:';

  final native.ShortcutManager _manager;

  /// Registrations waiting for the system's answer, by native id.
  final Map<int, Completer<void>> _pending = {};

  /// What to call when each registered shortcut is pressed, by native id.
  final Map<int, VoidCallback> _handlers = {};

  /// Starts listening to the native shortcut events, clears the shortcuts a previous run left registered (after
  /// a hot restart, the native manager outlives the isolate) and returns the registrar.
  static Future<SystemHotkeys> start() async {
    final hotkeys = SystemHotkeys._(native.ShortcutManager.instance);
    try {
      hotkeys._manager.addListener(hotkeys._onEvent);
      await hotkeys.unregisterAll();
    } on Object catch (err, stack) {
      _log.warning('Failed to set up the system shortcuts', err, stack);
    }
    return hotkeys;
  }

  @override
  Future<void> register(String id, Shortcut shortcut, VoidCallback onPressed) {
    final accelerator = shortcut.text;
    final nativeId = _manager.requestRegistration(
      native.ShortcutOptions(
        accelerator: accelerator,
        description: id,
        scope: native.ShortcutScope.global,
        enabled: true,
      ),
      '$_owner$id',
    );
    if (nativeId == 0) {
      return Future.error(HotkeyUnavailableException('$accelerator cannot be registered here'));
    }
    _handlers[nativeId] = onPressed;
    // Windows, macOS and X11 answer at once; the Wayland portal answers later through an event.
    final registered = _manager.getWithId(nativeId);
    if (registered != null) {
      registered.dispose();
      return Future.value();
    }
    if (!_manager.isRegistrationPending(nativeId)) {
      _handlers.remove(nativeId);
      return Future.error(HotkeyUnavailableException('$accelerator is taken by another app or the system'));
    }
    final result = Completer<void>();
    _pending[nativeId] = result;
    return result.future;
  }

  void _onEvent(native.ShortcutEvent event) {
    final id = event.shortcutId;
    switch (event) {
      case native.ShortcutRegisteredEvent():
        _pending.remove(id)?.complete();
      case native.ShortcutRegistrationFailedEvent(:final errorMessage):
        _handlers.remove(id);
        _pending.remove(id)?.completeError(HotkeyUnavailableException(errorMessage ?? 'refused by the system'));
      case native.ShortcutActivatedEvent():
        _handlers[id]?.call();
      case native.ShortcutUnregisteredEvent():
        _handlers.remove(id);
      case native.ShortcutReleasedEvent():
        break;
    }
  }

  @override
  Future<void> unregisterAll() async {
    for (final id in _pending.keys.toList()) {
      _manager.cancelRegistration(id);
      _pending.remove(id)?.completeError(const HotkeyUnavailableException('cancelled'));
    }
    _manager.cancelPendingRegistrations(_owner);
    for (final shortcut in _manager.getAll()) {
      if (shortcut.registrationKey?.startsWith(_owner) ?? false) _manager.unregisterWithId(shortcut.id);
      shortcut.dispose();
    }
    _handlers.clear();
  }
}

/// [HotkeyRegistrar] that registers nothing and accepts everything. For tests.
final class NoHotkeys implements HotkeyRegistrar {
  /// Creates the registrar.
  const NoHotkeys();

  @override
  Future<void> register(String id, Shortcut shortcut, VoidCallback onPressed) async {}

  @override
  Future<void> unregisterAll() async {}
}
