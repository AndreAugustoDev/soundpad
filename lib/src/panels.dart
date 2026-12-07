/// Stateless panels of the main window: sidebar, search row, volume, empty states and the
/// bottom bars. They render state they are given and report user intent through callbacks.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'audio.dart';
import 'i18n.dart';
import 'model.dart';
import 'pad.dart';
import 'theme.dart';
import 'ui.dart';

/// Width of the category sidebar.
const double sidebarWidth = 204;

/// Height of the search box.
const double _searchHeight = 34;

/// Left sidebar: app title, category list, and the settings button at the bottom.
class Sidebar extends StatelessWidget {
  /// Creates the sidebar listing [categories], with [selected] highlighted unless [searching].
  const Sidebar({
    super.key,
    required this.categories,
    required this.selected,
    required this.searching,
    required this.onSelect,
    required this.onOpenSettings,
    required this.settingsShortcutLabel,
  });

  /// Categories to list. The list is left out when the only one is the root category.
  final List<CategoryTab> categories;

  /// Index of the selected category.
  final int selected;

  /// Whether a search is active; no category is highlighted then.
  final bool searching;

  /// Called with the index of a clicked category.
  final ValueChanged<int> onSelect;

  /// Called when the user clicks the settings button.
  final VoidCallback onOpenSettings;

  /// Shortcut that opens the settings, shown in the button's tooltip, e.g. `Ctrl+,`.
  final String settingsShortcutLabel;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final t = context.t;
    final onlyRoot = categories.length == 1 && categories.first.isRoot;

    return Container(
      width: sidebarWidth,
      decoration: BoxDecoration(
        color: palette.panel,
        border: Border(right: BorderSide(color: palette.border)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SizedBox(width: 6),
              WaveIcon(size: 20, color: palette.accent),
              const SizedBox(width: 8),
              Text('Soundpad', style: semibold(16, color: palette.text)),
            ],
          ),
          const SizedBox(height: 14),
          // A library of loose files only has nothing to choose between.
          if (!onlyRoot)
            Padding(
              padding: const EdgeInsets.only(left: 9, bottom: 4),
              child: Text(t.sidebar.categories, style: TextStyle(fontSize: 11, color: palette.textMuted)),
            ),
          Expanded(
            child: onlyRoot
                ? const SizedBox.shrink()
                : ListView.separated(
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 2),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return CategoryRow(
                        key: ValueKey(category.name),
                        name: category.isRoot ? t.sidebar.rootCategory : category.name,
                        count: category.sounds.length,
                        selected: !searching && selected == index,
                        onTap: () => onSelect(index),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
          Tooltip(
            message: '${t.sidebar.settings} ($settingsShortcutLabel)',
            child: TextButton.icon(
              onPressed: onOpenSettings,
              icon: const Icon(Icons.settings_outlined, size: 16),
              label: Text(t.sidebar.settings),
              style: TextButton.styleFrom(
                alignment: AlignmentDirectional.centerStart,
                foregroundColor: palette.textMuted,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size.fromHeight(32),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Narrowest [SearchBox] that still shows its shortcut hint next to the placeholder.
const double _searchHintMinWidth = 220;

/// Pill-shaped search box with its shortcut hint, or a clear button while searching. The hint is left out when the
/// box is too narrow for it, so the placeholder stays readable.
class SearchBox extends StatelessWidget {
  /// Creates the search box editing [controller], focused through [focusNode].
  const SearchBox({super.key, required this.controller, required this.focusNode, required this.shortcutLabel});

  /// Text of the search.
  final TextEditingController controller;

  /// Focus of the text field, requested by the search shortcut.
  final FocusNode focusNode;

  /// Shortcut shown while the box is empty, e.g. `Ctrl+F`.
  final String shortcutLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => _build(context, constraints.maxWidth >= _searchHintMinWidth),
    );
  }

  Widget _build(BuildContext context, bool showHint) {
    final palette = Palette.of(context);
    final t = context.t;

    return Container(
      height: _searchHeight,
      padding: const EdgeInsets.only(left: 12, right: 6),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.border),
        borderRadius: BorderRadius.circular(_searchHeight / 2),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 17, color: palette.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              style: TextStyle(fontSize: 14, color: palette.text),
              decoration: InputDecoration.collapsed(
                hintText: t.topBar.searchHint,
                hintStyle: TextStyle(fontSize: 14, color: palette.textMuted),
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => value.text.isEmpty
                ? !showHint
                      ? const SizedBox.shrink()
                      : Container(
                          margin: const EdgeInsets.only(right: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: palette.surfaceHover,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(shortcutLabel, style: TextStyle(fontSize: 11, color: palette.textMuted)),
                        )
                : IconButton(
                    onPressed: controller.clear,
                    tooltip: t.topBar.clearSearch,
                    iconSize: 16,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Width the top bar needs for [VolumeControls] at full size next to a usable search box; below it, pass
/// `compact: true`.
const double volumeControlsFullWidth = 600;

/// Volume controls of the top bar: a mute toggle, a slider and the percentage for each player that can be heard.
///
/// Shows one control for the output while it plays alone, and two side by side while the monitor repeats the sound
/// on the system default ([AudioEngine.monitorActive]): the output's (remote, the chosen device) and the monitor's
/// (local, what the user hears). When [compact], the sliders are shorter and the percentage shows only while
/// dragging. Listens to [AudioEngine.levels] and [AudioEngine.monitorLevels] itself, so dragging a slider rebuilds
/// its control and nothing else.
class VolumeControls extends StatelessWidget {
  /// Creates the controls of [audio], shortened when [compact].
  const VolumeControls({super.key, required this.audio, this.compact = false});

  /// Engine whose volumes are shown and changed.
  final AudioEngine audio;

  /// Whether the top bar is narrow, so both controls fit next to the search box.
  final bool compact;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: audio,
    builder: (context, _) {
      final t = context.t.topBar;
      final device = audio.outputDevice;
      if (device == null || !audio.monitorActive) {
        return _VolumeControl(
          levels: audio.levels,
          onVolume: audio.setVolume,
          onMuted: audio.setMuted,
          icon: Icons.volume_up_outlined,
          muteTooltip: t.mute,
          unmuteTooltip: t.unmute,
        );
      }
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: compact ? 0 : 12,
        children: [
          _VolumeControl(
            levels: audio.levels,
            onVolume: audio.setVolume,
            onMuted: audio.setMuted,
            icon: Icons.cable,
            mutedIcon: Icons.volume_off_outlined,
            muteTooltip: t.muteOutput(device: device),
            unmuteTooltip: t.unmuteOutput(device: device),
            label: t.outputVolume(device: device),
            compact: compact,
          ),
          _VolumeControl(
            levels: audio.monitorLevels,
            onVolume: audio.setMonitorVolume,
            onMuted: audio.setMonitorMuted,
            icon: Icons.headphones_outlined,
            mutedIcon: Icons.headset_off_outlined,
            muteTooltip: t.muteMonitor,
            unmuteTooltip: t.unmuteMonitor,
            label: t.monitorVolume,
            compact: compact,
          ),
        ],
      );
    },
  );
}

/// Mute toggle, slider and percentage of one player's [levels].
class _VolumeControl extends StatelessWidget {
  const _VolumeControl({
    required this.levels,
    required this.onVolume,
    required this.onMuted,
    required this.icon,
    this.mutedIcon = Icons.volume_off_outlined,
    required this.muteTooltip,
    required this.unmuteTooltip,
    this.label,
    this.compact = false,
  });

  final ValueListenable<VolumeLevels> levels;
  final ValueChanged<double> onVolume;
  final ValueChanged<bool> onMuted;

  /// Icon of the toggle while sound is on.
  final IconData icon;

  /// Icon of the toggle while muted or at zero.
  final IconData mutedIcon;
  final String muteTooltip;
  final String unmuteTooltip;

  /// Semantic label of the slider, telling the controls apart.
  final String? label;

  /// Whether to shorten the slider and show the percentage only while dragging.
  final bool compact;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder(valueListenable: levels, builder: (context, levels, _) => _build(context, levels));

  Widget _build(BuildContext context, VolumeLevels levels) {
    final palette = Palette.of(context);
    final (:volume, :muted) = levels;
    final percent = '${(volume * 100).round()}%';

    Widget slider = Slider(
      value: volume,
      onChanged: muted ? null : onVolume,
      label: compact ? percent : null,
      showValueIndicator: compact ? ShowValueIndicator.onDrag : ShowValueIndicator.never,
    );
    if (label case final label?) slider = Semantics(label: label, child: slider);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: () => onMuted(!muted),
          tooltip: muted ? unmuteTooltip : muteTooltip,
          iconSize: 20,
          icon: Icon(muted || volume == 0 ? mutedIcon : icon),
        ),
        SizedBox(width: compact ? 56 : 90, child: slider),
        if (!compact)
          SizedBox(
            width: 40,
            child: Text(
              percent,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 11, color: palette.textMuted),
            ),
          ),
      ],
    );
  }
}

/// Centered message shown instead of the grid.
class EmptyState extends StatelessWidget {
  /// Creates a message with a [title], a [body] and optional [details] lines below it.
  const EmptyState({super.key, this.icon, required this.title, required this.body, this.details = const []});

  /// Large icon above the title.
  final IconData? icon;

  /// Heading of the message.
  final String title;

  /// Explanation under the heading.
  final String body;

  /// Extra lines under the body.
  final List<Widget> details;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 44, color: palette.textMuted), const SizedBox(height: 8)],
          Text(
            title,
            textAlign: TextAlign.center,
            style: semibold(20, color: palette.text),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: palette.text),
          ),
          for (final detail in details) ...[const SizedBox(height: 6), detail],
        ],
      ),
    );
  }
}

/// Dismissible error bar under the grid.
class StatusBar extends StatelessWidget {
  /// Creates the bar showing [message].
  const StatusBar({super.key, required this.message, required this.onDismiss});

  /// Error message in the active language.
  final String message;

  /// Called when the user dismisses the error.
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return _BottomBar(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: palette.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: TextStyle(fontSize: 13, color: palette.danger)),
          ),
          IconButton(
            onPressed: onDismiss,
            tooltip: context.t.errors.dismiss,
            iconSize: 16,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}

/// Bar under the grid showing the active track: thumbnail, name, category, progress and the stop button.
class NowPlayingBar extends StatelessWidget {
  /// Creates the bar for [sound] of [category], or an unknown sound when [sound] is `null`.
  const NowPlayingBar({
    super.key,
    required this.sound,
    required this.category,
    required this.progress,
    required this.onStop,
  });

  /// The playing sound, if it is still in the library.
  final SoundItem? sound;

  /// Name of the playing sound's category.
  final String category;

  /// Position of the active track.
  final ValueListenable<PlaybackPosition?> progress;

  /// Called when the user clicks the stop button.
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final t = context.t;
    final name = sound?.name ?? t.playback.unknownSound;
    final imagePath = sound?.imagePath;
    final timeStyle = TextStyle(
      fontSize: 11,
      color: palette.textMuted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final thumbnail = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(
        dimension: 34,
        child: imagePath != null
            ? Image.file(
                File(imagePath),
                fit: BoxFit.cover,
                cacheWidth: 96,
                errorBuilder: (_, _, _) => _thumb(context, name),
              )
            : _thumb(context, name),
      ),
    );

    return _BottomBar(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          thumbnail,
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: semibold(13, color: palette.text),
                ),
                Text(
                  category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: palette.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: ValueListenableBuilder<PlaybackPosition?>(
              valueListenable: progress,
              builder: (context, position, _) {
                if (position == null) return const SizedBox.shrink();
                final fraction = progressFraction(position.elapsed, position.total);
                return Row(
                  children: [
                    Text(formatDuration(position.elapsed), style: timeStyle),
                    const SizedBox(width: 10),
                    Expanded(
                      child: fraction == null
                          ? const SizedBox.shrink()
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: fraction,
                                minHeight: 4,
                                color: palette.accent,
                                backgroundColor: palette.border,
                              ),
                            ),
                    ),
                    const SizedBox(width: 10),
                    if (position.total != null) Text(formatDuration(position.total!), style: timeStyle),
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: 12),
          Tooltip(
            message: t.playback.stopHint,
            child: FilledButton.icon(
              onPressed: onStop,
              icon: const Icon(Icons.stop_rounded, size: 18),
              label: Text(t.playback.stop),
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccent,
                minimumSize: const Size(0, 30),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                textStyle: semibold(12.5),
                shape: const StadiumBorder(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Thumbnail of a sound without a cover: its pad color with the wave.
  Widget _thumb(BuildContext context, String name) {
    final colors = padColors(name, Theme.of(context).brightness);
    return ColoredBox(
      color: colors.fill,
      child: Center(child: WaveIcon(size: 18, color: Palette.of(context).accent)),
    );
  }
}

/// Frame of the bottom bars: the theme's panel color with a hairline on top.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: palette.panel,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: child,
    );
  }
}
