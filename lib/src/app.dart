/// Application root and main page: library sync, playback wiring, search, shortcuts and deferred actions.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../l10n/app_localizations.dart';
import 'audio.dart';
import 'i18n.dart' as i18n;
import 'model.dart';
import 'pad.dart';
import 'panels.dart';
import 'preferences.dart';
import 'scanner.dart';
import 'theme.dart';
import 'ui.dart';

final Logger _log = Logger('app');

/// How often the library is compared with the disk.
const Duration syncInterval = Duration(milliseconds: 500);

/// Whether shortcuts use ⌘ instead of Ctrl.
bool get _useMeta => defaultTargetPlatform == TargetPlatform.macOS;

/// Focuses the search box.
final SingleActivator searchShortcut = SingleActivator(LogicalKeyboardKey.keyF, control: !_useMeta, meta: _useMeta);

/// Root widget: owns the interface language and theme, and saves them as soon as they change.
class SoundpadApp extends StatefulWidget {
  /// Creates the app reading its saved language and theme from [preferences] and its sounds from [soundsDir].
  const SoundpadApp({super.key, required this.preferences, required this.soundsDir, required this.audio});

  /// Playback engine, owned and disposed by the caller.
  final AudioEngine audio;

  /// Saved language and theme.
  final Preferences preferences;

  /// Absolute path of the sounds library.
  final Directory soundsDir;

  @override
  State<SoundpadApp> createState() => _SoundpadAppState();
}

class _SoundpadAppState extends State<SoundpadApp> {
  late Locale _locale;
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    // Saved preferences win; without them the language follows the system and the theme too.
    final available = i18n.availableLocales();
    _locale =
        i18n.parseLocale(available, widget.preferences.language) ??
        i18n.detect(available, WidgetsBinding.instance.platformDispatcher.locales);
    _themeMode = widget.preferences.themeMode ?? ThemeMode.system;
  }

  void _setLocale(Locale locale) {
    setState(() => _locale = locale);
    _save();
  }

  void _setThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
    _save();
  }

  void _save() => unawaited(widget.preferences.save(locale: _locale, themeMode: _themeMode));

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Soundpad',
    debugShowCheckedModeBanner: false,
    locale: _locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    themeMode: _themeMode,
    home: HomePage(
      audio: widget.audio,
      soundsDir: widget.soundsDir,
      locale: _locale,
      onLocaleChanged: _setLocale,
      onThemeModeChanged: _setThemeMode,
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
  String message(AppLocalizations l10n);
}

/// The sounds folder could not be created.
final class CreateFolderError extends StatusError {
  /// Creates the error for [path] failing with [error].
  const CreateFolderError(super.path, super.error);

  @override
  String message(AppLocalizations l10n) => l10n.errorsCreateFolderFailed(path, error);
}

/// A sound file could not be deleted.
final class DeleteError extends StatusError {
  /// Creates the error for [path] failing with [error].
  const DeleteError(super.path, super.error);

  @override
  String message(AppLocalizations l10n) => l10n.errorsDeleteFailed(path, error);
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

/// The main window: sidebar, search row, pad grid and the bottom bars.
class HomePage extends StatefulWidget {
  /// Creates the page for the library in [soundsDir].
  const HomePage({
    super.key,
    required this.audio,
    required this.soundsDir,
    required this.locale,
    required this.onLocaleChanged,
    required this.onThemeModeChanged,
  });

  /// Playback engine.
  final AudioEngine audio;

  /// Absolute path of the sounds library.
  final Directory soundsDir;

  /// Active interface locale.
  final Locale locale;

  /// Called when the user picks a language.
  final ValueChanged<Locale> onLocaleChanged;

  /// Called when the user toggles the theme.
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  AudioEngine get _audio => widget.audio;
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode(debugLabel: 'search');
  Timer? _syncTimer;
  bool _syncing = false;
  List<CategoryTab> _categories = const [];
  int _selected = 0;
  StatusError? _statusError;

  String get _query => _search.text.trim();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    HardwareKeyboard.instance.addHandler(_onKey);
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
    if (mounted) _syncTimer = Timer.periodic(syncInterval, (_) => _syncLibrary());
  }

  /// Rescans the library and keeps the same category selected, tracked by name.
  Future<void> _syncLibrary() async {
    if (_syncing) return;
    _syncing = true;
    try {
      final scanned = await scanLibrary(widget.soundsDir);
      if (!mounted || scanned == null || sameLibrary(scanned, _categories)) return;
      final selectedName = _selected < _categories.length ? _categories[_selected].name : null;
      setState(() {
        _categories = scanned;
        final restored = scanned.indexWhere((c) => c.name == selectedName);
        _selected = restored >= 0 ? restored : _selected.clamp(0, scanned.isEmpty ? 0 : scanned.length - 1);
      });
    } finally {
      _syncing = false;
    }
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    HardwareKeyboard.instance.removeHandler(_onKey);
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Sounds to display: search matches from every category, or the selected category.
  List<SoundItem> _visibleSounds() {
    final query = _query.toLowerCase();
    if (query.isEmpty) return _selected < _categories.length ? _categories[_selected].sounds : const [];
    return [
      for (final category in _categories)
        for (final sound in category.sounds)
          if (sound.name.toLowerCase().contains(query)) sound,
    ];
  }

  /// The active track and the name of its category, looked up in the library.
  (SoundItem, String)? _playingSound() {
    final path = _audio.currentPath;
    if (path == null) return null;
    for (final category in _categories) {
      for (final sound in category.sounds) {
        if (sound.path == path) return (sound, category.name);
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
    }
  }

  /// Shows the delete confirmation dialog; `true` when the user confirms.
  Future<bool> _confirmDelete(String path) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        final palette = Palette.of(context);
        return AlertDialog(
          title: Text(l10n.deleteTitle),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.deleteBody(p.basename(path))),
                const SizedBox(height: 4),
                Text(l10n.deleteIrreversible, style: TextStyle(color: palette.textMuted)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.deleteCancel)),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: Text(l10n.deleteConfirm),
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
    } on FileSystemException catch (err) {
      _log.severe('Failed to delete sound file $path', err);
      if (mounted) setState(() => _statusError = DeleteError(path, err.osError?.message ?? err.message));
    }
    await _syncLibrary();
  }

  /// Shows a pad's context menu at [position] and applies the chosen entry.
  Future<void> _showPadMenu(SoundItem sound, bool isPlaying, Offset position) async {
    final l10n = AppLocalizations.of(context);
    final palette = Palette.of(context);
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final action = await showMenu<PadAction>(
      context: context,
      position: RelativeRect.fromRect(position & Size.zero, Offset.zero & overlay.size),
      items: [
        PopupMenuItem(
          enabled: false,
          height: 30,
          child: Text(sound.name, style: semibold(13, color: palette.text)),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: isPlaying ? const StopAction() : PlayAction(sound.path),
          child: _MenuEntry(
            icon: isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
            label: isPlaying ? l10n.playbackStop : l10n.playbackPlay,
          ),
        ),
        PopupMenuItem(
          value: AskDeleteAction(sound.path),
          child: _MenuEntry(icon: Icons.delete_outline, label: l10n.deleteMenu, color: palette.danger),
        ),
      ],
    );
    if (action != null) await _apply(action);
  }

  /// Global shortcuts: [searchShortcut] focuses search, `Esc` runs [_onEscape].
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

  void _toggleTheme() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    widget.onThemeModeChanged(dark ? ThemeMode.light : ThemeMode.dark);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final searching = _query.isNotEmpty;

    return Scaffold(
      body: ListenableBuilder(
        listenable: _audio,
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
                locale: widget.locale,
                onLocaleChanged: widget.onLocaleChanged,
                onToggleTheme: _toggleTheme,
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
                            Row(
                              children: [
                                Expanded(
                                  child: SearchBox(
                                    controller: _search,
                                    focusNode: _searchFocus,
                                    shortcutLabel: _useMeta ? '⌘F' : 'Ctrl+F',
                                  ),
                                ),
                                const SizedBox(width: 12),
                                VolumeControls(audio: _audio),
                              ],
                            ),
                            Expanded(child: _buildGrid(context)),
                          ],
                        ),
                      ),
                    ),
                    if (_statusError case final error?)
                      StatusBar(message: error.message(l10n), onDismiss: () => setState(() => _statusError = null)),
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

  /// The grid heading and pads, or an empty-state message.
  Widget _buildGrid(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = Palette.of(context);

    if (_categories.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: EmptyState(
          icon: Icons.folder_open_outlined,
          title: l10n.emptyNoCategoriesTitle,
          body: l10n.emptyNoCategoriesBody,
          details: [
            SelectableText(
              widget.soundsDir.path,
              style: TextStyle(fontFamily: 'monospace', fontSize: 13, color: palette.text),
            ),
            Text(l10n.emptyCoverTip, style: TextStyle(fontSize: 13, color: palette.textMuted)),
          ],
        ),
      );
    }

    final sounds = _visibleSounds();
    final title = _query.isEmpty ? _categories[_selected].name : l10n.gridSearchResults;
    final heading = GridHeading(title: title, count: sounds.length);

    if (sounds.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading,
          Center(
            child: _query.isEmpty
                ? EmptyState(title: l10n.emptyFolderTitle, body: l10n.emptyFolderBody)
                : EmptyState(title: l10n.emptyNoMatchesTitle, body: l10n.emptyNoMatchesBody(_query)),
          ),
        ],
      );
    }

    final preferred = calculateComfortableSide(
      sounds.map((s) => s.name),
      const TextStyle(fontFamily: fontFamily, fontSize: padTitleSize),
      MediaQuery.textScalerOf(context),
    );
    final playingPath = _audio.currentPath;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading,
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final fit = fitSquareToWidth(preferred, constraints.maxWidth);
              return GridView.builder(
                padding: const EdgeInsets.only(bottom: 16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: fit.columns,
                  mainAxisSpacing: padSpacing,
                  crossAxisSpacing: padSpacing,
                ),
                itemCount: sounds.length,
                itemBuilder: (context, index) {
                  final sound = sounds[index];
                  final isPlaying = sound.path == playingPath;
                  return SoundPad(
                    key: ValueKey(sound.path),
                    sound: sound,
                    side: fit.side,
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
  const _MenuEntry({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? Palette.of(context).text;
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(fontSize: 14, color: color)),
      ],
    );
  }
}
