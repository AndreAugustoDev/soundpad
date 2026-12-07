/// The state of the main window: the library shown, kept in step with the disk, the selected category, the search,
/// the status error and the sounds' shortcuts.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../data/repositories/library/covers.dart';
import '../../../data/repositories/library/rename.dart';
import '../../../data/repositories/playback/audio_engine.dart';
import '../../../data/repositories/shortcuts/hotkey_bindings.dart';
import '../../../data/repositories/shortcuts/shortcuts_file.dart';
import '../../../data/services/hotkeys/system_hotkeys.dart';
import '../../../data/services/library_scanner.dart';
import '../../../domain/models/category_tab.dart';
import '../../../domain/models/names.dart';
import '../../../domain/models/shortcut.dart';
import '../../../domain/models/sound_item.dart';
import '../../../utils/io.dart';
import '../../settings/view_model/settings_view_model.dart';
import 'status_error.dart';

final Logger _log = Logger('home');

/// How often the library is compared with the disk.
const Duration syncInterval = Duration(milliseconds: 500);

/// The main window's state, applied by `HomeScreen`.
///
/// Rescans the library every [syncInterval] while the window shows, follows [SettingsViewModel.library] when the
/// settings switch it, and carries out what the user asks of a pad (play, stop, delete, rename, set a cover or a
/// shortcut), showing failures in [statusError]. Notifies listeners when any of that, or a shortcut, changes;
/// playback itself is on [audio], which notifies on its own.
class HomeViewModel extends ChangeNotifier {
  /// Creates the state for the library chosen in [settings], playing through [audio] and registering the sounds'
  /// shortcuts with [registrar]. Nothing is read until [start].
  HomeViewModel({
    required this.audio,
    required SettingsViewModel settings,
    HotkeyRegistrar registrar = const NoHotkeys(),
  }) : _settings = settings,
       _library = settings.library {
    _hotkeys = HotkeyBindings(library: _library.path, registrar: registrar, onPressed: _onHotkey)
      ..addListener(notifyListeners);
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    settings.addListener(_onSettings);
  }

  /// Playback engine.
  final AudioEngine audio;

  final SettingsViewModel _settings;
  late final HotkeyBindings _hotkeys;
  Timer? _syncTimer;
  bool _syncing = false;
  bool _disposed = false;

  /// Set when a sync is asked for while one runs: that pass may have read the disk before the change it should
  /// show, so another one follows.
  bool _resync = false;

  /// Pauses the disk polling while the window is hidden, as when minimized.
  late final AppLifecycleListener _lifecycle;

  /// The sounds shown for a library, selection and search, kept until one of them changes.
  ({Object key, List<SoundItem> sounds})? _visible;

  /// The categories of the library, in sidebar order.
  List<CategoryTab> get categories => _categories;
  List<CategoryTab> _categories = const [];

  /// Index of the selected category in [categories].
  int get selected => _selected;
  int _selected = 0;

  /// The failure the status bar shows, if any.
  StatusError? get statusError => _statusError;
  StatusError? _statusError;

  /// The library shown, which follows [SettingsViewModel.library].
  Directory get library => _library;
  Directory _library;

  /// Bumped when the app replaces a cover, so pads reload images whose path did not change.
  int get coverRevision => _coverRevision;
  int _coverRevision = 0;

  /// The search, trimmed; empty when not searching.
  String get query => _query;
  String _query = '';

  set query(String text) {
    final trimmed = text.trim();
    if (trimmed == _query) return;
    _query = trimmed;
    notifyListeners();
  }

  /// The sounds' keyboard shortcuts, kept in step with the library's shortcuts file.
  HotkeyBindings get hotkeys => _hotkeys;

  /// The shortcut bound to the sound at [path], if any.
  Shortcut? shortcutOf(String path) => _hotkeys.shortcutOf(path);

  /// Whether the system refused the shortcut bound to the sound at [path].
  bool shortcutFailed(String path) => _hotkeys.failures.containsKey(libraryKey(_library.path, path));

  /// Selects the category at [index].
  void select(int index) {
    if (index == _selected) return;
    _selected = index;
    notifyListeners();
  }

  /// Hides the status bar.
  void dismissError() {
    if (_statusError == null) return;
    _statusError = null;
    notifyListeners();
  }

  void _fail(StatusError error) {
    if (_disposed) return;
    _statusError = error;
    notifyListeners();
  }

  /// Creates the sounds folder if needed, loads the library and starts polling the disk.
  Future<void> start() async {
    final dir = _library;
    try {
      if (!await dir.exists()) await dir.create(recursive: true);
    } on FileSystemException catch (err) {
      _log.severe('Failed to create sounds directory ${dir.path}', err);
      _fail(CreateFolderError(dir.path, err.detail));
    }
    await sync();
    if (!_disposed) _startPolling();
  }

  /// Shows the new library when the settings switch it: the old one's sounds, shortcuts and errors go away.
  void _onSettings() {
    final library = _settings.library;
    if (p.equals(library.path, _library.path)) return;
    _library = library;
    _categories = const [];
    _selected = 0;
    _statusError = null;
    notifyListeners();
    unawaited(_switchLibrary());
  }

  Future<void> _switchLibrary() async {
    await _hotkeys.switchLibrary(_library.path);
    if (!_disposed) await start();
  }

  void _startPolling() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(syncInterval, (_) => sync(requested: false));
  }

  /// Stops reading the disk while the window is hidden, and catches up as soon as it shows again.
  void _onLifecycle(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused || AppLifecycleState.detached:
        _syncTimer?.cancel();
        _syncTimer = null;
      case AppLifecycleState.resumed || AppLifecycleState.inactive:
        if (_syncTimer != null) return;
        unawaited(sync());
        _startPolling();
    }
  }

  /// Rescans the library and keeps the same category selected, tracked by name.
  ///
  /// A [requested] sync, as after a rename, runs again when it finds a pass under way, since that pass may have
  /// read the disk before the change; a timer tick ([requested] `false`) is simply skipped.
  Future<void> sync({bool requested = true}) async {
    if (_syncing) {
      if (requested) _resync = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _resync = false;
        await _syncOnce();
      } while (_resync && !_disposed);
    } finally {
      _syncing = false;
    }
  }

  Future<void> _syncOnce() async {
    // Picks up edits made to the shortcuts file by hand.
    await _hotkeys.reload();
    final library = _library;
    final scanned = await scanLibrary(library);
    // A pass that started before a library switch read the old one; the pass that follows reads the new one.
    if (_disposed || library != _library || scanned == null || sameLibrary(scanned, _categories)) return;
    final selectedName = _selected < _categories.length ? _categories[_selected].name : null;
    _categories = scanned;
    final restored = scanned.indexWhere((c) => c.name == selectedName);
    _selected = restored >= 0 ? restored : _selected.clamp(0, scanned.isEmpty ? 0 : scanned.length - 1);
    notifyListeners();
  }

  /// Sounds to display: search matches from every category, ignoring case and accents, or the selected category.
  ///
  /// The same list comes back until the library, the selection or the search change, so the screen can skip
  /// measuring it again.
  List<SoundItem> visibleSounds() {
    final query = foldName(_query);
    final key = (_categories, _selected, query);
    if (_visible case (key: final cached, :final sounds) when cached == key) return sounds;
    final List<SoundItem> sounds;
    if (query.isEmpty) {
      sounds = _selected < _categories.length ? _categories[_selected].sounds : const [];
    } else {
      sounds = [
        for (final category in _categories)
          for (final sound in category.sounds)
            if (foldName(sound.name).contains(query)) sound,
      ];
    }
    _visible = (key: key, sounds: sounds);
    return sounds;
  }

  /// The active track and its category, looked up in the library.
  (SoundItem, CategoryTab)? playingSound() {
    final path = audio.currentPath;
    if (path == null) return null;
    for (final category in _categories) {
      for (final sound in category.sounds) {
        if (sound.path == path) return (sound, category);
      }
    }
    return null;
  }

  /// Plays the sound at [path].
  Future<void> play(String path) => audio.play(path);

  /// Stops playback.
  Future<void> stop() => audio.stop();

  /// A shortcut was pressed: plays the sound at [libraryPath] inside the library, or stops it if it is playing.
  void _onHotkey(String libraryPath) {
    final wanted = libraryPath.toLowerCase();
    for (final category in _categories) {
      for (final sound in category.sounds) {
        if (libraryKey(_library.path, sound.path).toLowerCase() != wanted) continue;
        unawaited(audio.currentPath == sound.path ? stop() : play(sound.path));
        return;
      }
    }
    _log.warning('Shortcut pressed for $libraryPath, which is not in the library');
  }

  /// Runs [body], as a dialog recording keys, with the shortcuts off meanwhile so their keys reach it.
  Future<T> withShortcutsPaused<T>(Future<T> Function() body) async {
    await _hotkeys.pause();
    try {
      return await body();
    } finally {
      await _hotkeys.resume();
    }
  }

  /// Binds [shortcut] to the sound at [path] (or unbinds it when `null`), showing why it failed if it did.
  Future<void> bindShortcut(String path, Shortcut? shortcut) async {
    try {
      await _hotkeys.bind(path, shortcut);
    } on FileSystemException catch (err) {
      _log.severe('Failed to save the shortcuts', err);
      _showShortcutsSaveError(err);
      return;
    }
    if (shortcut == null) return;
    final failure = _hotkeys.failures[libraryKey(_library.path, path)];
    if (failure != null) {
      final keys = shortcut.label(defaultTargetPlatform);
      _fail(ShortcutError(path, ShortcutProblem.unavailable, failure, keys: keys));
    }
  }

  /// Shows in the status bar that the shortcuts file could not be written, as [err] says.
  void _showShortcutsSaveError(FileSystemException err) {
    final file = p.join(_library.path, shortcutsFileName);
    _fail(ShortcutError(file, ShortcutProblem.save, err.detail));
  }

  /// Renames the sound at [path] to [name], stopping it first if it is playing, then shows the result.
  Future<void> rename(String path, String name) async {
    // The output streams the file from disk, which keeps it open.
    if (audio.currentPath == path) await audio.stop();
    String? renamed;
    try {
      renamed = await renameSound(path, name);
    } on RenameException catch (err) {
      // The audio file may have moved even though a cover did not: its shortcut must follow it all the same.
      renamed = err.renamedTo;
      final detail = err.problem == RenameProblem.exists ? name : err.detail;
      _fail(RenameError(path, err.problem, detail));
    }
    if (renamed != null) {
      try {
        await _hotkeys.move(path, renamed);
      } on FileSystemException catch (err) {
        _log.severe('Renamed $path but failed to save its shortcut', err);
        _showShortcutsSaveError(err);
      }
    }
    await sync();
  }

  /// Makes the image from [source] the cover of the sound at [path], then shows the new cover or the failure.
  Future<void> replaceCover(String path, CoverSource source) async {
    try {
      await setCover(path, source);
    } on CoverException catch (err) {
      _fail(CoverError(path, err.problem, err.detail));
      return;
    }
    // The decoded image of a replaced file with the same name would otherwise stay on screen.
    imageCache
      ..clear()
      ..clearLiveImages();
    if (_disposed) return;
    _coverRevision++;
    notifyListeners();
    await sync();
  }

  /// Permanently deletes [path] from disk, stopping it first if it is playing.
  Future<void> delete(String path) async {
    if (audio.currentPath == path) await audio.stop();
    try {
      await File(path).delete();
      _log.info('Deleted sound file $path');
      if (_hotkeys.shortcutOf(path) != null) await bindShortcut(path, null);
    } on FileSystemException catch (err) {
      _log.severe('Failed to delete sound file $path', err);
      _fail(DeleteError(path, err.detail));
    }
    await sync();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _syncTimer?.cancel();
    _lifecycle.dispose();
    _settings.removeListener(_onSettings);
    _hotkeys.dispose();
    super.dispose();
  }
}
