/// The sounds' system-wide keyboard shortcuts: [HotkeyBindings] reads them from the library's `shortcuts.yml`,
/// registers them with the system through a [HotkeyRegistrar] and writes the file when the app changes them.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

import '../../../domain/models/shortcut.dart';
import '../../services/hotkeys/system_hotkeys.dart';
import 'shortcuts_file.dart';

final Logger _log = Logger('hotkeys');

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
