/// System-wide keyboard shortcuts bound to sounds, saved in the library's [shortcutsFileName].
///
/// The file lists the keys of the sounds placed directly in the library, then each category (tab) with the keys
/// of its sounds, by file name, and can be edited by hand:
///
/// ```yaml
/// bell.mp3: Ctrl+Alt+0
/// memes:
///   airhorn.mp3: Ctrl+Alt+1
/// music:
///   intro.flac: F9
/// ```
///
/// Keys are modifiers ([Shortcut.parse] reads `Ctrl`, `Alt`, `Shift` and `Meta`, also written `Win`, `Cmd` or
/// `Super`) and one key, joined by `+`: the accelerator format of `nativeapi`, which registers them, so its
/// [ShortcutManager.isValidAccelerator] decides which key names exist and no list of keys is kept here.
/// [HotkeyBindings] reads the file, registers the shortcuts with the system through a [HotkeyRegistrar] and
/// writes the file when the app changes them.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:nativeapi/nativeapi.dart' as native;
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../domain/models/shortcut.dart';

final Logger _log = Logger('hotkeys');

/// Name of the shortcuts file in the library folder.
const String shortcutsFileName = 'shortcuts.yml';

/// The key of the sound at [audioPath] in [shortcutsFileName]: its path inside [library], with `/` separators.
String libraryKey(String library, String audioPath) => p.posix.joinAll(p.split(p.relative(audioPath, from: library)));

/// Reads the bindings in a [shortcutsFileName]'s [contents], keyed by library path (`category/file`, or `file` for a
/// sound placed directly in the library). Entries that are neither a file name with a combination [Shortcut.parse]
/// reads nor a category holding such entries are skipped and reported to [onInvalid].
Map<String, Shortcut> parseShortcutsFile(String contents, {void Function(String entry)? onInvalid}) {
  final Object? document;
  try {
    document = loadYaml(contents);
  } on YamlException catch (err) {
    onInvalid?.call(err.message);
    return {};
  }
  if (document == null) return {};
  if (document is! YamlMap) {
    onInvalid?.call('$document');
    return {};
  }
  final bindings = <String, Shortcut>{};
  for (final MapEntry(key: category, value: sounds) in document.entries) {
    // A file name with its keys at the top level is a sound placed directly in the library.
    if (category is String && category.isNotEmpty && sounds is String) {
      if (Shortcut.parse(sounds) case final shortcut?) {
        bindings[category] = shortcut;
      } else {
        onInvalid?.call('$category: $sounds');
      }
      continue;
    }
    if (category is! String || category.isEmpty || sounds is! YamlMap) {
      onInvalid?.call('$category: $sounds');
      continue;
    }
    for (final MapEntry(key: file, value: keys) in sounds.entries) {
      final shortcut = keys is String ? Shortcut.parse(keys) : null;
      if (file is String && file.isNotEmpty && shortcut != null) {
        bindings['$category/$file'] = shortcut;
      } else {
        onInvalid?.call('$category/$file: $keys');
      }
    }
  }
  return bindings;
}

/// The contents of a [shortcutsFileName] holding [bindings], after a comment on the format: the sounds placed
/// directly in the library first, then one block per category, each sorted by name.
String writeShortcutsFile(Map<String, Shortcut> bindings) {
  final root = <String, Shortcut>{};
  final byCategory = <String, Map<String, Shortcut>>{};
  for (final MapEntry(key: path, value: shortcut) in bindings.entries) {
    final slash = path.indexOf('/');
    if (slash < 0) {
      root[path] = shortcut;
    } else {
      (byCategory[path.substring(0, slash)] ??= {})[path.substring(slash + 1)] = shortcut;
    }
  }
  final buffer = StringBuffer()
    ..writeln('# Soundpad keyboard shortcuts, active in every app:')
    ..writeln('# <file in the library folder>: <keys>')
    ..writeln('# <category>:')
    ..writeln('#   <file>: <keys>')
    ..writeln('# Keys: Ctrl, Alt, Shift, Meta (Win/Cmd/Super) and one key such as A, 1, F9, Num5, Space, Up.');
  for (final file in root.keys.toList()..sort()) {
    buffer.writeln('${_quote(file)}: ${root[file]?.text}');
  }
  for (final category in byCategory.keys.toList()..sort()) {
    buffer.writeln('${_quote(category)}:');
    final sounds = byCategory[category] ?? const {};
    for (final file in sounds.keys.toList()..sort()) {
      buffer.writeln('  ${_quote(file)}: ${sounds[file]?.text}');
    }
  }
  return buffer.toString();
}

/// [name] as a double-quoted YAML key: names may hold `:`, `#` or start with characters YAML reads as syntax.
String _quote(String name) => '"${name.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';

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

/// The shortcuts bound to the sounds of a library, kept in step with its [shortcutsFileName] and registered with
/// the system while not [paused].
///
/// Notifies listeners when the bindings or their registration failures change.
class HotkeyBindings extends ChangeNotifier {
  /// Creates the bindings of the library in `library`, registered through [registrar]. [onPressed] receives the
  /// library path of the sound whose shortcut was pressed.
  HotkeyBindings({required this._library, required this._registrar, required this.onPressed});

  String _library;

  /// Absolute path of the library folder.
  String get library => _library;

  /// Called with a sound's library path when its shortcut is pressed.
  final ValueChanged<String> onPressed;

  final HotkeyRegistrar _registrar;
  Map<String, Shortcut> _bindings = const {};
  Map<String, String> _failures = const {};

  /// The file's last contents read or written; `null` when it does not exist.
  String? _lastContents;

  bool _paused = false;

  /// Set by [dispose]: nothing is registered or notified afterwards, even by a pass still queued or a read still
  /// under way.
  bool _disposed = false;

  /// Serializes registrations, so a slow one never overlaps the next.
  Future<void> _queue = Future.value();

  File get _file => File(p.join(library, shortcutsFileName));

  /// Shortcuts by library path.
  Map<String, Shortcut> get bindings => _bindings;

  /// Why shortcuts could not be registered, by library path.
  Map<String, String> get failures => _failures;

  /// Whether the shortcuts are off, as while a new one is being recorded.
  bool get paused => _paused;

  /// The library path bound to [audioPath]'s shortcut entry, matched without regard to case.
  String? _entryOf(String audioPath) {
    final wanted = libraryKey(library, audioPath).toLowerCase();
    for (final path in _bindings.keys) {
      if (path.toLowerCase() == wanted) return path;
    }
    return null;
  }

  /// The shortcut of the sound at [audioPath], if it has one.
  Shortcut? shortcutOf(String audioPath) => _bindings[_entryOf(audioPath)];

  /// The library path of the sound [shortcut] is bound to, if any.
  String? ownerOf(Shortcut shortcut) {
    for (final MapEntry(:key, :value) in _bindings.entries) {
      if (value == shortcut) return key;
    }
    return null;
  }

  /// Rereads the file and registers its shortcuts again when it changed since the last read or write, as after an
  /// edit by hand. Cheap otherwise: one small read.
  Future<void> reload() async {
    final file = _file;
    String? contents;
    try {
      contents = await file.readAsString();
    } on PathNotFoundException {
      contents = null;
    } on FileSystemException catch (err) {
      _log.warning('Failed to read ${file.path}', err);
      return;
    }
    // A read that started before a library switch belongs to the old library.
    if (_disposed || file.path != _file.path || contents == _lastContents) return;
    _lastContents = contents;
    _bindings = contents == null
        ? const {}
        : parseShortcutsFile(contents, onInvalid: (entry) => _log.warning('Ignoring shortcut entry "$entry"'));
    notifyListeners();
    await _registerAll();
  }

  /// Switches to the library in [library]: the current shortcuts are released, and those of its file are read
  /// by the next [reload].
  Future<void> switchLibrary(String library) async {
    if (p.equals(library, _library)) return;
    _library = library;
    _lastContents = null;
    _bindings = const {};
    notifyListeners();
    await _registerAll();
    await reload();
  }

  /// Binds [shortcut] to the sound at [audioPath], or unbinds it when `null`, and saves the file. The shortcut
  /// leaves any other sound it was bound to.
  ///
  /// Throws a [FileSystemException] when the file cannot be written; the bindings in memory still change.
  Future<void> bind(String audioPath, Shortcut? shortcut) async {
    final updated = {
      for (final MapEntry(:key, :value) in _bindings.entries)
        if (key != _entryOf(audioPath) && value != shortcut) key: value,
      libraryKey(library, audioPath): ?shortcut,
    };
    await _replace(updated);
  }

  /// Moves the shortcut of the sound at [from] to the sound now at [to], after a rename.
  Future<void> move(String from, String to) async {
    final entry = _entryOf(from);
    final shortcut = _bindings[entry];
    if (entry == null || shortcut == null) return;
    await _replace({
      for (final MapEntry(:key, :value) in _bindings.entries)
        if (key != entry) key: value,
      libraryKey(library, to): shortcut,
    });
  }

  Future<void> _replace(Map<String, Shortcut> updated) async {
    _bindings = updated;
    notifyListeners();
    final contents = writeShortcutsFile(updated);
    _lastContents = contents;
    final registration = _registerAll();
    await _file.writeAsString(contents, flush: true);
    _log.info('Saved ${updated.length} shortcuts to ${_file.path}');
    await registration;
  }

  /// Turns every shortcut off, so its keys reach the app, until [resume].
  Future<void> pause() async {
    _paused = true;
    await _registerAll();
  }

  /// Turns the shortcuts back on after [pause].
  Future<void> resume() async {
    _paused = false;
    await _registerAll();
  }

  /// Registers the current bindings from scratch, recording which ones the system refused.
  ///
  /// Never completes with an error: a failed pass is logged, so the passes queued after it still run.
  Future<void> _registerAll() =>
      _queue = _queue.then((_) => _registerAllNow()).catchError((Object err, StackTrace stack) {
        _log.severe('Failed to register the shortcuts', err, stack);
      });

  Future<void> _registerAllNow() async {
    if (_disposed) return;
    final failures = <String, String>{};
    try {
      await _registrar.unregisterAll();
    } on Object catch (err, stack) {
      _log.warning('Failed to unregister the shortcuts', err, stack);
    }
    if (!_paused) {
      for (final MapEntry(key: path, value: shortcut) in _bindings.entries) {
        if (_disposed) return;
        try {
          await _registrar.register(path, shortcut, () => onPressed(path));
        } on HotkeyUnavailableException catch (err) {
          _log.warning('Shortcut ${shortcut.text} for $path is unavailable: ${err.detail}');
          failures[path] = err.detail;
        } on Object catch (err, stack) {
          // Anything else from the native side only costs this shortcut, shown as refused.
          _log.severe('Failed to register shortcut ${shortcut.text} for $path', err, stack);
          failures[path] = '$err';
        }
      }
    }
    if (!_disposed && !mapEquals(failures, _failures)) {
      _failures = failures;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    // After the passes already queued, so none of them registers a shortcut again.
    unawaited(
      _queue
          .then((_) => _registrar.unregisterAll())
          .catchError((Object err) => _log.warning('Failed to unregister', err)),
    );
    super.dispose();
  }
}
