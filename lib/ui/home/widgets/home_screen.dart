/// The main window: sidebar, search row, pad grid and the bottom bars, drawn from a [HomeViewModel].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../data/repositories/library/covers.dart';
import '../../../data/repositories/playback/audio_engine.dart';
import '../../../data/services/hotkeys/system_hotkeys.dart';
import '../../../domain/models/shortcut.dart';
import '../../../domain/models/sound_item.dart';
import '../../core/localization/i18n.dart';
import '../../core/themes/theme.dart';
import '../../pad_menu/widgets/cover_dialog.dart';
import '../../pad_menu/widgets/delete_dialog.dart';
import '../../pad_menu/widgets/rename_dialog.dart';
import '../../pad_menu/widgets/shortcut_dialog.dart';
import '../../settings/view_model/settings_view_model.dart';
import '../../settings/widgets/settings_screen.dart';
import '../view_model/home_view_model.dart';
import '../view_model/pad_action.dart';
import 'bottom_bars.dart';
import 'empty_state.dart';
import 'pad_layout.dart';
import 'search_box.dart';
import 'sidebar.dart';
import 'sound_pad.dart';
import 'volume_controls.dart';

/// Space between the search row and the pads.
const double _gridTopGap = 12;

/// Whether shortcuts use ⌘ instead of Ctrl.
bool get _useMeta => defaultTargetPlatform == TargetPlatform.macOS;

/// Focuses the search box.
final SingleActivator searchShortcut = SingleActivator(LogicalKeyboardKey.keyF, control: !_useMeta, meta: _useMeta);

/// Opens the settings page.
final SingleActivator settingsShortcut = SingleActivator(LogicalKeyboardKey.comma, control: !_useMeta, meta: _useMeta);

/// The main window: sidebar, search row, pad grid and the bottom bars.
///
/// Its [HomeViewModel] holds the library and carries out what the user asks; the screen shows it, asks through
/// dialogs and turns pad clicks and menu entries into [PadAction]s.
class HomeScreen extends StatefulWidget {
  /// Creates the page for the library chosen in [settings], following it when it changes.
  const HomeScreen({super.key, required this.audio, required this.settings, this.hotkeys = const NoHotkeys()});

  /// Registers the sounds' keyboard shortcuts with the system.
  final HotkeyRegistrar hotkeys;

  /// Playback engine.
  final AudioEngine audio;

  /// Language, theme and library folder, edited on the settings page.
  final SettingsViewModel settings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeViewModel _model = HomeViewModel(
    audio: widget.audio,
    settings: widget.settings,
    registrar: widget.hotkeys,
  );
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode(debugLabel: 'search');

  /// The comfortable pad side measured for a list of sounds and text scale, kept until either changes.
  ({List<SoundItem> sounds, TextScaler scaler, double side})? _measured;

  AudioEngine get _audio => widget.audio;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => _model.query = _search.text);
    _model.addListener(_onModel);
    HardwareKeyboard.instance.addHandler(_onKey);
    unawaited(_model.start());
  }

  void _onModel() => setState(() {});

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _model
      ..removeListener(_onModel)
      ..dispose();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// [calculateComfortableSide] of [sounds], measured once per list and text scale.
  double _preferredSide(List<SoundItem> sounds, TextScaler scaler) {
    if (_measured case (sounds: final cached, scaler: final cachedScaler, :final side)
        when identical(cached, sounds) && cachedScaler == scaler) {
      return side;
    }
    final side = calculateComfortableSide(
      sounds.map((s) => s.name),
      TextStyle(fontFamily: fontFamily, fontSize: padTitleSize),
      scaler,
    );
    _measured = (sounds: sounds, scaler: scaler, side: side);
    return side;
  }

  /// Applies an action collected from the grid or a menu, after rendering, asking through a dialog first when it
  /// needs an answer.
  Future<void> _apply(PadAction action) async {
    switch (action) {
      case PlayAction(:final path):
        await _model.play(path);
      case StopAction():
        await _model.stop();
      case AskDeleteAction(:final path):
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => DeleteDialog(path: path),
        );
        if (confirmed ?? false) await _model.delete(path);
      case AskCoverAction(:final path):
        final source = await showDialog<CoverSource>(context: context, builder: (_) => const CoverDialog());
        if (source != null) await _model.replaceCover(path, source);
      case AskRenameAction(:final path):
        final name = await showDialog<String>(
          context: context,
          builder: (_) => RenameDialog(name: p.basenameWithoutExtension(path), extension: p.extension(path)),
        );
        if (name != null) await _model.rename(path, name);
      case AskShortcutAction(:final path):
        final result = await _model.withShortcutsPaused(
          () async => mounted
              ? await showDialog<({Shortcut? shortcut})>(
                  context: context,
                  builder: (_) => ShortcutDialog(path: path, bindings: _model.hotkeys),
                )
              : null,
        );
        if (result != null) await _model.bindShortcut(path, result.shortcut);
    }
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
            trailing: _model.shortcutOf(sound.path)?.label(defaultTargetPlatform),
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
  Future<void> _openSettings() =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SettingsScreen(settings: widget.settings)));

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final searching = _model.query.isNotEmpty;

    return Scaffold(
      body: ListenableBuilder(
        listenable: _audio,
        builder: (context, _) {
          final playing = _model.playingSound();
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Sidebar(
                categories: _model.categories,
                selected: _model.selected,
                searching: searching,
                onSelect: (index) {
                  // Picking a category leaves the search, since search results ignore the selection.
                  _model.select(index);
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
                    if (_model.statusError case final error?)
                      StatusBar(message: error.message(t), onDismiss: _model.dismissError),
                    if (_audio.isPlaying)
                      NowPlayingBar(
                        sound: playing?.$1,
                        category: switch (playing?.$2) {
                          null => '',
                          final category when category.isRoot => t.sidebar.rootCategory,
                          final category => category.name,
                        },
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

    if (_model.categories.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: EmptyState(
          icon: Icons.folder_open_outlined,
          title: t.empty.libraryTitle,
          body: t.empty.libraryBody,
          details: [
            SelectableText(_model.library.path, style: TextStyle(fontSize: 13, color: palette.text)),
            Text(t.empty.coverTip, style: TextStyle(fontSize: 13, color: palette.textMuted)),
          ],
        ),
      );
    }

    final sounds = _model.visibleSounds();

    if (sounds.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: _gridTopGap),
          child: _model.query.isEmpty
              ? EmptyState(title: t.empty.folderTitle, body: t.empty.folderBody)
              : EmptyState(
                  title: t.empty.noMatchesTitle,
                  body: t.empty.noMatchesBody(query: _model.query),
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
                  final shortcut = _model.shortcutOf(sound.path);
                  return SoundPad(
                    key: ValueKey(sound.path),
                    sound: sound,
                    side: fit.side,
                    coverRevision: _model.coverRevision,
                    shortcut: shortcut?.label(defaultTargetPlatform),
                    shortcutFailed: shortcut != null && _model.shortcutFailed(sound.path),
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
