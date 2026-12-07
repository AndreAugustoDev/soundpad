/// Application root and main page: library sync, playback wiring, search, shortcuts and deferred actions.
library;

import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'audio.dart';
import 'covers.dart';
import 'hotkeys.dart';
import 'i18n.dart';
import 'model.dart';
import 'pad.dart';
import 'panels.dart';
import 'preferences.dart';
import 'rename.dart';
import 'scanner.dart';
import 'settings.dart';
import 'theme.dart';
import 'ui.dart';

final Logger _log = Logger('app');

/// Space between the search row and the pads.
const double _gridTopGap = 12;

/// How often the library is compared with the disk.
const Duration syncInterval = Duration(milliseconds: 500);

/// Whether shortcuts use ⌘ instead of Ctrl.
bool get _useMeta => defaultTargetPlatform == TargetPlatform.macOS;

/// Focuses the search box.
final SingleActivator searchShortcut = SingleActivator(LogicalKeyboardKey.keyF, control: !_useMeta, meta: _useMeta);

/// Opens the settings page.
final SingleActivator settingsShortcut = SingleActivator(LogicalKeyboardKey.comma, control: !_useMeta, meta: _useMeta);

/// Root widget: applies the interface language and theme held by its [SettingsController].
class SoundpadApp extends StatefulWidget {
  /// Creates the app reading its saved language and theme from [preferences] and its sounds from [soundsDir].
  const SoundpadApp({
    super.key,
    required this.preferences,
    required this.soundsDir,
    required this.audio,
    this.hotkeys = const NoHotkeys(),
  });

  /// Playback engine, owned and disposed by the caller.
  final AudioEngine audio;

  /// Registers the sounds' keyboard shortcuts with the system.
  final HotkeyRegistrar hotkeys;

  /// Saved language and theme.
  final Preferences preferences;

  /// Absolute path of the sounds library.
  final Directory soundsDir;

  @override
  State<SoundpadApp> createState() => _SoundpadAppState();
}

class _SoundpadAppState extends State<SoundpadApp> {
  late final SettingsController _settings = SettingsController.load(
    widget.preferences,
    WidgetsBinding.instance.platformDispatcher.locales,
    widget.audio,
  );

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _settings,
    builder: (context, _) => MaterialApp(
      title: 'Soundpad',
      debugShowCheckedModeBanner: false,
      locale: _settings.locale,
      supportedLocales: supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: _settings.themeMode,
      home: HomePage(audio: widget.audio, soundsDir: widget.soundsDir, settings: _settings, hotkeys: widget.hotkeys),
    ),
  );
}

/// A user-facing error, stored unformatted so it follows language changes.
sealed class StatusError {
  const StatusError(this.path, this.error);

  /// Path the failed operation was about.
  final String path;

  /// Description of the cause, from the operating system.
  final String error;

  /// The message in the active language.
  String message(Translations t);
}

/// The sounds folder could not be created.
final class CreateFolderError extends StatusError {
  /// Creates the error for [path] failing with [error].
  const CreateFolderError(super.path, super.error);

  @override
  String message(Translations t) => t.errors.createFolderFailed(path: path, error: error);
}

/// A sound file could not be deleted.
final class DeleteError extends StatusError {
  /// Creates the error for [path] failing with [error].
  const DeleteError(super.path, super.error);

  @override
  String message(Translations t) => t.errors.deleteFailed(path: path, error: error);
}

/// A sound's cover could not be set.
final class CoverError extends StatusError {
  /// Creates the error for the sound at [path] failing with [problem], described by [error].
  const CoverError(super.path, this.problem, super.error);

  /// What went wrong.
  final CoverProblem problem;

  @override
  String message(Translations t) {
    final name = p.basenameWithoutExtension(path);
    return switch (problem) {
      CoverProblem.notImage => t.errors.coverNotImage(name: name),
      CoverProblem.tooLarge => t.errors.coverTooLarge(name: name, maxMb: maxCoverBytes ~/ (1024 * 1024)),
      CoverProblem.download => t.errors.coverDownloadFailed(name: name, error: error),
      CoverProblem.file => t.errors.coverSaveFailed(name: name, error: error),
    };
  }
}

/// A sound could not be renamed.
final class RenameError extends StatusError {
  /// Creates the error for the sound at [path] failing with [problem]; [error] is the operating system's
  /// description, or the wanted name when it is taken.
  const RenameError(super.path, this.problem, super.error);

  /// What went wrong.
  final RenameProblem problem;

  @override
  String message(Translations t) => switch (problem) {
    RenameProblem.exists => t.errors.renameExists(name: error),
    RenameProblem.file => t.errors.renameFailed(name: p.basenameWithoutExtension(path), error: error),
  };
}

/// Why a keyboard shortcut does not work.
enum ShortcutProblem {
  /// The system refused it, as when another app owns it.
  unavailable,

  /// The shortcuts file could not be written.
  save,
}

/// A keyboard shortcut could not be registered or saved.
final class ShortcutError extends StatusError {
  /// Creates the error for [problem]: [path] is the sound for [ShortcutProblem.unavailable], with its [keys], and
  /// the shortcuts file for [ShortcutProblem.save]; [error] is the system's description.
  const ShortcutError(super.path, this.problem, super.error, {this.keys = ''});

  /// What went wrong.
  final ShortcutProblem problem;

  /// The refused combination, as shown to the user.
  final String keys;

  @override
  String message(Translations t) => switch (problem) {
    ShortcutProblem.unavailable => t.errors.shortcutUnavailable(
      keys: keys,
      name: p.basenameWithoutExtension(path),
      error: error,
    ),
    ShortcutProblem.save => t.errors.shortcutSaveFailed(path: path, error: error),
  };
}

/// User intent collected while rendering a pad, applied by [_HomePageState._apply].
sealed class PadAction {
  const PadAction();
}

/// Play the file at [path].
final class PlayAction extends PadAction {
  /// Creates the action playing [path].
  const PlayAction(this.path);

  /// Audio file to play.
  final String path;
}

/// Stop playback.
final class StopAction extends PadAction {
  /// Creates the action stopping playback.
  const StopAction();
}

/// Ask for confirmation, then delete the file at [path].
final class AskDeleteAction extends PadAction {
  /// Creates the action asking to delete [path].
  const AskDeleteAction(this.path);

  /// Audio file to delete.
  final String path;
}

/// Ask for a new name, then rename the sound at [path] and its covers.
final class AskRenameAction extends PadAction {
  /// Creates the action asking to rename [path].
  const AskRenameAction(this.path);

  /// Audio file to rename.
  final String path;
}

/// Ask for an image, by web address or file, and make it the cover of the sound at [path].
final class AskCoverAction extends PadAction {
  /// Creates the action asking for a cover for [path].
  const AskCoverAction(this.path);

  /// Audio file whose cover changes.
  final String path;
}

/// Ask for a key combination, then bind it to the sound at [path] system-wide.
final class AskShortcutAction extends PadAction {
  /// Creates the action asking for a shortcut for [path].
  const AskShortcutAction(this.path);

  /// Audio file the shortcut plays.
  final String path;
}

/// The main window: sidebar, search row, pad grid and the bottom bars.
class HomePage extends StatefulWidget {
  /// Creates the page for the library in [soundsDir].
  const HomePage({
    super.key,
    required this.audio,
    required this.soundsDir,
    required this.settings,
    this.hotkeys = const NoHotkeys(),
  });

  /// Registers the sounds' keyboard shortcuts with the system.
  final HotkeyRegistrar hotkeys;

  /// Playback engine.
  final AudioEngine audio;

  /// Absolute path of the sounds library.
  final Directory soundsDir;

  /// Language and theme, edited on the settings page.
  final SettingsController settings;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  AudioEngine get _audio => widget.audio;
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode(debugLabel: 'search');
  Timer? _syncTimer;
  bool _syncing = false;

  /// Set when a sync is asked for while one runs: that pass may have read the disk before the change it should
  /// show, so another one follows.
  bool _resync = false;

  /// Pauses the disk polling while the window is hidden, as when minimized.
  late final AppLifecycleListener _lifecycle;

  /// The sounds shown for a library, selection and search, kept until one of them changes.
  ({Object key, List<SoundItem> sounds})? _visible;

  /// The comfortable pad side measured for a list of sounds and text scale, kept until either changes.
  ({List<SoundItem> sounds, TextScaler scaler, double side})? _measured;
  List<CategoryTab> _categories = const [];
  int _selected = 0;
  StatusError? _statusError;

  /// The sounds' keyboard shortcuts, kept in step with the library's shortcuts file.
  late final HotkeyBindings _hotkeys = HotkeyBindings(
    library: widget.soundsDir.path,
    registrar: widget.hotkeys,
    onPressed: _onHotkey,
  );

  /// Bumped when the app replaces a cover, so pads reload images whose path did not change.
  int _coverRevision = 0;

  String get _query => _search.text.trim();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    HardwareKeyboard.instance.addHandler(_onKey);
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    unawaited(_start());
  }

  /// Creates the sounds folder if needed, loads the library and starts polling the disk.
  Future<void> _start() async {
    final dir = widget.soundsDir;
    try {
      if (!await dir.exists()) await dir.create(recursive: true);
    } on FileSystemException catch (err) {
      _log.severe('Failed to create sounds directory ${dir.path}', err);
      if (mounted) setState(() => _statusError = CreateFolderError(dir.path, err.osError?.message ?? err.message));
    }
    await _syncLibrary();
    if (mounted) _startPolling();
  }

  void _startPolling() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(syncInterval, (_) => _syncLibrary(requested: false));
  }

  /// Stops reading the disk while the window is hidden, and catches up as soon as it shows again.
  void _onLifecycle(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused || AppLifecycleState.detached:
        _syncTimer?.cancel();
        _syncTimer = null;
      case AppLifecycleState.resumed || AppLifecycleState.inactive:
        if (_syncTimer != null) return;
        unawaited(_syncLibrary());
        _startPolling();
    }
  }

  /// Rescans the library and keeps the same category selected, tracked by name.
  ///
  /// A [requested] sync, as after a rename, runs again when it finds a pass under way, since that pass may have
  /// read the disk before the change; a timer tick ([requested] `false`) is simply skipped.
  Future<void> _syncLibrary({bool requested = true}) async {
    if (_syncing) {
      if (requested) _resync = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _resync = false;
        await _syncOnce();
      } while (_resync && mounted);
    } finally {
      _syncing = false;
    }
  }

  Future<void> _syncOnce() async {
    // Picks up edits made to the shortcuts file by hand.
    await _hotkeys.reload();
    final scanned = await scanLibrary(widget.soundsDir);
    if (!mounted || scanned == null || sameLibrary(scanned, _categories)) return;
    final selectedName = _selected < _categories.length ? _categories[_selected].name : null;
    setState(() {
      _categories = scanned;
      final restored = scanned.indexWhere((c) => c.name == selectedName);
      _selected = restored >= 0 ? restored : _selected.clamp(0, scanned.isEmpty ? 0 : scanned.length - 1);
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _lifecycle.dispose();
    HardwareKeyboard.instance.removeHandler(_onKey);
    _hotkeys.dispose();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Sounds to display: search matches from every category, ignoring case and accents, or the selected category.
  ///
  /// The same list comes back until the library, the selection or the search change, so [_preferredSide] can
  /// skip measuring it again.
  List<SoundItem> _visibleSounds() {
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

  /// [calculateComfortableSide] of [sounds], measured once per list and text scale.
  double _preferredSide(List<SoundItem> sounds, TextScaler scaler) {
    if (_measured case (sounds: final cached, scaler: final cachedScaler, :final side)
        when identical(cached, sounds) && cachedScaler == scaler) {
      return side;
    }
    final side = calculateComfortableSide(
      sounds.map((s) => s.name),
      const TextStyle(fontFamily: fontFamily, fontSize: padTitleSize),
      scaler,
    );
    _measured = (sounds: sounds, scaler: scaler, side: side);
    return side;
  }

  /// The active track and the name of its category, looked up in the library.
  (SoundItem, String)? _playingSound() {
    final path = _audio.currentPath;
    if (path == null) return null;
    for (final category in _categories) {
      for (final sound in category.sounds) {
        if (sound.path != path) continue;
        return (sound, category.isRoot ? context.t.sidebar.rootCategory : category.name);
      }
    }
    return null;
  }

  /// Applies an action collected from the grid or a menu, after rendering.
  Future<void> _apply(PadAction action) async {
    switch (action) {
      case PlayAction(:final path):
        await _audio.play(path);
      case StopAction():
        await _audio.stop();
      case AskDeleteAction(:final path):
        if (await _confirmDelete(path)) await _deleteSound(path);
      case AskCoverAction(:final path):
        final source = await showDialog<CoverSource>(context: context, builder: (_) => const _CoverDialog());
        if (source != null) await _setCover(path, () => setCover(path, source));
      case AskRenameAction(:final path):
        final name = await showDialog<String>(
          context: context,
          builder: (_) => _RenameDialog(name: p.basenameWithoutExtension(path), extension: p.extension(path)),
        );
        if (name != null) await _renameSound(path, name);
      case AskShortcutAction(:final path):
        await _askShortcut(path);
    }
  }

  /// A shortcut was pressed: plays the sound at [libraryPath] inside the library, or stops it if it is playing.
  void _onHotkey(String libraryPath) {
    final wanted = libraryPath.toLowerCase();
    for (final category in _categories) {
      for (final sound in category.sounds) {
        if (libraryKey(widget.soundsDir.path, sound.path).toLowerCase() != wanted) continue;
        unawaited(_apply(_audio.currentPath == sound.path ? const StopAction() : PlayAction(sound.path)));
        return;
      }
    }
    _log.warning('Shortcut pressed for $libraryPath, which is not in the library');
  }

  /// Asks for a key combination for the sound at [path], with the shortcuts off meanwhile so its keys reach the
  /// dialog, then binds it.
  Future<void> _askShortcut(String path) async {
    await _hotkeys.pause();
    final ({Shortcut? shortcut})? result;
    try {
      if (!mounted) return;
      result = await showDialog<({Shortcut? shortcut})>(
        context: context,
        builder: (_) => _ShortcutDialog(path: path, bindings: _hotkeys),
      );
    } finally {
      await _hotkeys.resume();
    }
    if (result == null) return;
    await _bindShortcut(path, result.shortcut);
  }

  /// Binds [shortcut] to the sound at [path] (or unbinds it when `null`), showing why it failed if it did.
  Future<void> _bindShortcut(String path, Shortcut? shortcut) async {
    try {
      await _hotkeys.bind(path, shortcut);
    } on FileSystemException catch (err) {
      _log.severe('Failed to save the shortcuts', err);
      final file = p.join(widget.soundsDir.path, shortcutsFileName);
      if (mounted) {
        setState(() => _statusError = ShortcutError(file, ShortcutProblem.save, err.osError?.message ?? err.message));
      }
      return;
    }
    if (shortcut == null) return;
    final failure = _hotkeys.failures[libraryKey(widget.soundsDir.path, path)];
    if (failure != null && mounted) {
      final keys = shortcut.label(defaultTargetPlatform);
      setState(() => _statusError = ShortcutError(path, ShortcutProblem.unavailable, failure, keys: keys));
    }
  }

  /// Renames the sound at [path] to [name], stopping it first if it is playing, then shows the result.
  Future<void> _renameSound(String path, String name) async {
    // The output streams the file from disk, which keeps it open.
    if (_audio.currentPath == path) await _audio.stop();
    String? renamed;
    try {
      renamed = await renameSound(path, name);
    } on RenameException catch (err) {
      // The audio file may have moved even though a cover did not: its shortcut must follow it all the same.
      renamed = err.renamedTo;
      final detail = err.problem == RenameProblem.exists ? name : err.detail;
      if (mounted) setState(() => _statusError = RenameError(path, err.problem, detail));
    }
    if (renamed != null) {
      try {
        await _hotkeys.move(path, renamed);
      } on FileSystemException catch (err) {
        _log.severe('Renamed $path but failed to save its shortcut', err);
        final file = p.join(widget.soundsDir.path, shortcutsFileName);
        if (mounted) {
          setState(() => _statusError = ShortcutError(file, ShortcutProblem.save, err.osError?.message ?? err.message));
        }
      }
    }
    await _syncLibrary();
  }

  /// Runs [save], which writes a cover for [path], then shows the new cover or the failure.
  Future<void> _setCover(String path, Future<String> Function() save) async {
    try {
      await save();
    } on CoverException catch (err) {
      if (mounted) setState(() => _statusError = CoverError(path, err.problem, err.detail));
      return;
    }
    // The decoded image of a replaced file with the same name would otherwise stay on screen.
    imageCache
      ..clear()
      ..clearLiveImages();
    if (mounted) setState(() => _coverRevision++);
    await _syncLibrary();
  }

  /// Shows the delete confirmation dialog; `true` when the user confirms.
  Future<bool> _confirmDelete(String path) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final t = context.t;
        final palette = Palette.of(context);
        return AlertDialog(
          title: Text(t.delete.title),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.delete.body(fileName: p.basename(path))),
                const SizedBox(height: 4),
                Text(t.delete.irreversible, style: TextStyle(color: palette.textMuted)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(t.delete.cancel)),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: Text(t.delete.confirm),
              style: FilledButton.styleFrom(
                backgroundColor: palette.danger,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
              ),
            ),
          ],
        );
      },
    );
    return confirmed ?? false;
  }

  /// Permanently deletes [path] from disk, stopping it first if it is playing.
  Future<void> _deleteSound(String path) async {
    if (_audio.currentPath == path) await _audio.stop();
    try {
      await File(path).delete();
      _log.info('Deleted sound file $path');
      if (_hotkeys.shortcutOf(path) != null) await _bindShortcut(path, null);
    } on FileSystemException catch (err) {
      _log.severe('Failed to delete sound file $path', err);
      if (mounted) setState(() => _statusError = DeleteError(path, err.osError?.message ?? err.message));
    }
    await _syncLibrary();
  }

  /// Shows a pad's context menu at [position] and applies the chosen entry.
  Future<void> _showPadMenu(SoundItem sound, bool isPlaying, Offset position) async {
    final t = context.t;
    final palette = Palette.of(context);
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final action = await showMenu<PadAction>(
      context: context,
      position: RelativeRect.fromRect(position & Size.zero, Offset.zero & overlay.size),
      items: [
        // The header names the sound; clicking it, or its pencil, renames it.
        PopupMenuItem(
          value: AskRenameAction(sound.path),
          height: 34,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  sound.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: semibold(13, color: palette.text),
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: t.rename.menu,
                child: Icon(Icons.edit_outlined, size: 16, color: palette.textMuted),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: isPlaying ? const StopAction() : PlayAction(sound.path),
          child: _MenuEntry(
            icon: isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
            label: isPlaying ? t.playback.stop : t.playback.play,
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: AskCoverAction(sound.path),
          child: _MenuEntry(icon: Icons.image_outlined, label: t.cover.menu),
        ),
        PopupMenuItem(
          value: AskShortcutAction(sound.path),
          child: _MenuEntry(
            icon: Icons.keyboard_outlined,
            label: t.shortcut.menu,
            trailing: _hotkeys.shortcutOf(sound.path)?.label(defaultTargetPlatform),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: AskDeleteAction(sound.path),
          child: _MenuEntry(icon: Icons.delete_outline, label: t.delete.menu, color: palette.danger),
        ),
      ],
    );
    if (action != null) await _apply(action);
  }

  /// Global shortcuts: [searchShortcut] focuses search, [settingsShortcut] opens the settings, `Esc` runs
  /// [_onEscape].
  ///
  /// A keyboard handler rather than `Shortcuts`, so the keys work wherever the focus is, including nowhere
  /// after a click on a pad. They are ignored while a dialog or menu (another route) is on top.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !(ModalRoute.of(context)?.isCurrent ?? false)) return false;
    final keyboard = HardwareKeyboard.instance;
    if (searchShortcut.accepts(event, keyboard)) {
      _searchFocus.requestFocus();
      return true;
    }
    if (settingsShortcut.accepts(event, keyboard)) {
      unawaited(_openSettings());
      return true;
    }
    if (const SingleActivator(LogicalKeyboardKey.escape).accepts(event, keyboard)) {
      _onEscape();
      return true;
    }
    return false;
  }

  /// `Esc`: clears the search, or else stops playback.
  void _onEscape() {
    if (_search.text.isNotEmpty) {
      _search.clear();
    } else {
      unawaited(_audio.stop());
    }
  }

  /// Shows the settings page over the main window until the user leaves it.
  Future<void> _openSettings() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SettingsPage(settings: widget.settings, soundsDir: widget.soundsDir),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final searching = _query.isNotEmpty;

    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([_audio, _hotkeys]),
        builder: (context, _) {
          final playing = _playingSound();
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Sidebar(
                categories: _categories,
                selected: _selected,
                searching: searching,
                onSelect: (index) {
                  // Picking a category leaves the search, since search results ignore the selection.
                  setState(() => _selected = index);
                  _search.clear();
                },
                onOpenSettings: () => unawaited(_openSettings()),
                settingsShortcutLabel: _useMeta ? '⌘,' : 'Ctrl+,',
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LayoutBuilder(
                              builder: (context, constraints) => Row(
                                children: [
                                  Expanded(
                                    child: SearchBox(
                                      controller: _search,
                                      focusNode: _searchFocus,
                                      shortcutLabel: _useMeta ? '⌘F' : 'Ctrl+F',
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  VolumeControls(
                                    audio: _audio,
                                    compact: constraints.maxWidth < volumeControlsFullWidth,
                                  ),
                                ],
                              ),
                            ),
                            Expanded(child: _buildGrid(context)),
                          ],
                        ),
                      ),
                    ),
                    if (_statusError case final error?)
                      StatusBar(message: error.message(t), onDismiss: () => setState(() => _statusError = null)),
                    if (_audio.isPlaying)
                      NowPlayingBar(
                        sound: playing?.$1,
                        category: playing?.$2 ?? '',
                        progress: _audio.progress,
                        onStop: () => unawaited(_audio.stop()),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The pads, or an empty-state message.
  Widget _buildGrid(BuildContext context) {
    final t = context.t;
    final palette = Palette.of(context);

    if (_categories.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: EmptyState(
          icon: Icons.folder_open_outlined,
          title: t.empty.libraryTitle,
          body: t.empty.libraryBody,
          details: [
            SelectableText(widget.soundsDir.path, style: TextStyle(fontSize: 13, color: palette.text)),
            Text(t.empty.coverTip, style: TextStyle(fontSize: 13, color: palette.textMuted)),
          ],
        ),
      );
    }

    final sounds = _visibleSounds();

    if (sounds.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: _gridTopGap),
          child: _query.isEmpty
              ? EmptyState(title: t.empty.folderTitle, body: t.empty.folderBody)
              : EmptyState(
                  title: t.empty.noMatchesTitle,
                  body: t.empty.noMatchesBody(query: _query),
                ),
        ),
      );
    }

    final preferred = _preferredSide(sounds, MediaQuery.textScalerOf(context));
    final playingPath = _audio.currentPath;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final fit = fitSquareToWidth(preferred, constraints.maxWidth);
              return GridView.builder(
                padding: const EdgeInsets.only(top: _gridTopGap, bottom: 16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: fit.columns,
                  mainAxisSpacing: padSpacing,
                  crossAxisSpacing: padSpacing,
                ),
                itemCount: sounds.length,
                itemBuilder: (context, index) {
                  final sound = sounds[index];
                  final isPlaying = sound.path == playingPath;
                  final shortcut = _hotkeys.shortcutOf(sound.path);
                  return SoundPad(
                    key: ValueKey(sound.path),
                    sound: sound,
                    side: fit.side,
                    coverRevision: _coverRevision,
                    shortcut: shortcut?.label(defaultTargetPlatform),
                    shortcutFailed:
                        shortcut != null &&
                        _hotkeys.failures.containsKey(libraryKey(widget.soundsDir.path, sound.path)),
                    isPlaying: isPlaying,
                    progress: _audio.progress,
                    onTap: () => unawaited(_apply(isPlaying ? const StopAction() : PlayAction(sound.path))),
                    onContextMenu: (position) => unawaited(_showPadMenu(sound, isPlaying, position)),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// An icon and a label in a context menu entry.
class _MenuEntry extends StatelessWidget {
  const _MenuEntry({required this.icon, required this.label, this.color, this.trailing});

  final IconData icon;
  final String label;
  final Color? color;

  /// Muted text at the end of the row, such as the current shortcut.
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final color = this.color ?? palette.text;
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(fontSize: 14, color: color)),
        if (trailing case final trailing?) ...[
          const SizedBox(width: 24),
          const Spacer(),
          Text(trailing, style: TextStyle(fontSize: 12, color: palette.textMuted)),
        ],
      ],
    );
  }
}

/// Asks for a cover image: a pasted web address or file path, or a file picked through the folder button.
/// Pops the [CoverSource], or nothing when cancelled.
class _CoverDialog extends StatefulWidget {
  const _CoverDialog();

  @override
  State<_CoverDialog> createState() => _CoverDialogState();
}

class _CoverDialogState extends State<_CoverDialog> {
  final TextEditingController _text = TextEditingController();

  /// Why the file picker failed to open, from the system; unformatted, so it follows language changes.
  String? _pickerError;

  /// The typed or picked source when it can be used.
  CoverSource? get _source => parseCoverSource(_text.text);

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (_source case final source?) Navigator.of(context).pop(source);
  }

  /// Shows the system file picker and puts the chosen image's path in the field.
  Future<void> _browse() async {
    final t = context.t;
    setState(() => _pickerError = null);
    try {
      final file = await openFile(
        acceptedTypeGroups: [XTypeGroup(label: t.cover.imageFiles, extensions: supportedImageExtensions.toList())],
      );
      if (file != null) _text.text = file.path;
    } on Object catch (err, stack) {
      _log.severe('Failed to open the file picker', err, stack);
      if (mounted) setState(() => _pickerError = '$err');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final palette = Palette.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: palette.border),
    );
    return AlertDialog(
      title: Text(t.cover.title),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _text,
              autofocus: true,
              keyboardType: TextInputType.url,
              onSubmitted: (_) => _submit(),
              style: TextStyle(fontSize: 14, color: palette.text),
              decoration: InputDecoration(
                hintText: t.cover.fieldHint,
                hintStyle: TextStyle(fontSize: 14, color: palette.textMuted),
                isDense: true,
                filled: true,
                fillColor: palette.surface,
                border: border,
                enabledBorder: border,
                suffixIcon: IconButton(
                  onPressed: () => unawaited(_browse()),
                  tooltip: t.cover.browse,
                  icon: const Icon(Icons.folder_open_outlined, size: 18),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.cover.formatsHint(maxMb: maxCoverBytes ~/ (1024 * 1024)),
              style: TextStyle(fontSize: 12, color: palette.textMuted),
            ),
            if (_pickerError case final error?) ...[
              const SizedBox(height: 6),
              Text(
                t.errors.filePickerFailed(error: error),
                style: TextStyle(fontSize: 12, color: palette.danger),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.cover.cancel)),
        FilledButton(
          onPressed: _source == null ? null : _submit,
          style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius))),
          child: Text(t.cover.confirm),
        ),
      ],
    );
  }
}

/// Asks for a sound's new name, without its [extension], which is shown but kept. Pops the name, or nothing
/// when cancelled or unchanged.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.name, required this.extension});

  /// The current name, selected for replacement.
  final String name;

  /// The file's extension with its dot, such as `.mp3`.
  final String extension;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.name)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.name.length);

  String get _name => _text.text.trim();

  bool get _valid => isValidSoundName(_name);

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_valid) return;
    Navigator.of(context).pop(_name == widget.name ? null : _name);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final palette = Palette.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: palette.border),
    );
    return AlertDialog(
      title: Text(t.rename.title),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _text,
              autofocus: true,
              onSubmitted: (_) => _submit(),
              style: TextStyle(fontSize: 14, color: palette.text),
              decoration: InputDecoration(
                suffixText: widget.extension,
                suffixStyle: TextStyle(fontSize: 14, color: palette.textMuted),
                isDense: true,
                filled: true,
                fillColor: palette.surface,
                border: border,
                enabledBorder: border,
              ),
            ),
            if (!_valid && _text.text.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                t.rename.invalid(characters: forbiddenNameCharacters.split('').join(' ')),
                style: TextStyle(fontSize: 12, color: palette.danger),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.rename.cancel)),
        FilledButton(
          onPressed: _valid ? _submit : null,
          style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius))),
          child: Text(t.rename.confirm),
        ),
      ],
    );
  }
}

/// Records a key combination for the sound at [path]. Pops `(shortcut: ..)` with the new combination, or with
/// `null` to remove the current one; pops nothing when cancelled.
class _ShortcutDialog extends StatefulWidget {
  const _ShortcutDialog({required this.path, required this.bindings});

  /// Audio file the shortcut is for.
  final String path;

  /// Current bindings, to show the sound's shortcut and the one another sound already uses.
  final HotkeyBindings bindings;

  @override
  State<_ShortcutDialog> createState() => _ShortcutDialogState();
}

class _ShortcutDialogState extends State<_ShortcutDialog> {
  final FocusNode _focus = FocusNode(debugLabel: 'shortcut');
  late final Shortcut? _current = widget.bindings.shortcutOf(widget.path);
  late Shortcut? _recorded = _current;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  bool get _canSave {
    final recorded = _recorded;
    return recorded != null && recorded.isAllowed && recorded != _current;
  }

  /// Records the combination pressed; `Esc` alone still closes the dialog.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    final pressed = Shortcut.fromKeyEvent(event, keyboard);
    if (pressed == null) {
      return event is KeyDownEvent && event.physicalKey != PhysicalKeyboardKey.escape
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    if (pressed == const Shortcut('Escape')) return KeyEventResult.ignored;
    setState(() => _recorded = pressed);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final palette = Palette.of(context);
    final platform = defaultTargetPlatform;
    final meta = metaKeyName(platform);
    final recorded = _recorded;
    final owner = recorded == null ? null : widget.bindings.ownerOf(recorded);
    final ownedElsewhere =
        owner != null && owner.toLowerCase() != libraryKey(widget.bindings.library, widget.path).toLowerCase();

    return AlertDialog(
      title: Text(t.shortcut.title(name: p.basenameWithoutExtension(widget.path))),
      content: SizedBox(
        width: 420,
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: palette.accent),
                ),
                child: Text(
                  recorded?.label(platform) ?? t.shortcut.prompt,
                  style: recorded == null
                      ? TextStyle(fontSize: 14, color: palette.textMuted)
                      : semibold(18, color: palette.text),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t.shortcut.hint(meta: meta),
                style: TextStyle(fontSize: 12, color: palette.textMuted),
              ),
              if (recorded != null && !recorded.isAllowed) ...[
                const SizedBox(height: 6),
                Text(
                  t.shortcut.needsModifier(meta: meta),
                  style: TextStyle(fontSize: 12, color: palette.danger),
                ),
              ] else if (ownedElsewhere) ...[
                const SizedBox(height: 6),
                Text(
                  t.shortcut.taken(name: p.basenameWithoutExtension(owner)),
                  style: TextStyle(fontSize: 12, color: palette.warning),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (_current != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop((shortcut: null)),
            style: TextButton.styleFrom(foregroundColor: palette.danger),
            child: Text(t.shortcut.remove),
          ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.shortcut.cancel)),
        FilledButton(
          onPressed: _canSave ? () => Navigator.of(context).pop((shortcut: recorded)) : null,
          style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius))),
          child: Text(t.shortcut.confirm),
        ),
      ],
    );
  }
}
