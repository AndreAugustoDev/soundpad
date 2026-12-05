/// Stateless panels of the main window: sidebar, search row, volume, grid heading, empty states and the
/// bottom bars. They render state they are given and report user intent through callbacks.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'audio.dart';
import 'i18n.dart' as i18n;
import 'model.dart';
import 'pad.dart';
import 'theme.dart';
import 'ui.dart';

/// Width of the category sidebar.
const double sidebarWidth = 204;

/// Height of the search box.
const double _searchHeight = 34;

/// Left sidebar: app title, category list, and the language picker and theme toggle at the bottom.
class Sidebar extends StatelessWidget {
  /// Creates the sidebar listing [categories], with [selected] highlighted unless [searching].
  const Sidebar({
    super.key,
    required this.categories,
    required this.selected,
    required this.searching,
    required this.onSelect,
    required this.locale,
    required this.onLocaleChanged,
    required this.onToggleTheme,
  });

  /// Categories to list.
  final List<CategoryTab> categories;

  /// Index of the selected category.
  final int selected;

  /// Whether a search is active; no category is highlighted then.
  final bool searching;

  /// Called with the index of a clicked category.
  final ValueChanged<int> onSelect;

  /// Active interface locale.
  final Locale locale;

  /// Called when the user picks a language.
  final ValueChanged<Locale> onLocaleChanged;

  /// Called when the user clicks the theme toggle.
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final l10n = AppLocalizations.of(context);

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
          Padding(
            padding: const EdgeInsets.only(left: 9, bottom: 4),
            child: Text(l10n.sidebarCategories, style: TextStyle(fontSize: 11, color: palette.textMuted)),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(height: 2),
              itemBuilder: (context, index) {
                final category = categories[index];
                return CategoryRow(
                  key: ValueKey(category.name),
                  name: category.name,
                  count: category.sounds.length,
                  selected: !searching && selected == index,
                  onTap: () => onSelect(index),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          _Preferences(locale: locale, onLocaleChanged: onLocaleChanged, onToggleTheme: onToggleTheme),
        ],
      ),
    );
  }
}

/// Language picker and theme toggle at the bottom of the sidebar.
class _Preferences extends StatelessWidget {
  const _Preferences({required this.locale, required this.onLocaleChanged, required this.onToggleTheme});

  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final l10n = AppLocalizations.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    const side = 30.0;

    return Row(
      children: [
        Expanded(
          child: Tooltip(
            message: l10n.topBarLanguage,
            child: PopupMenuButton<Locale>(
              initialValue: locale,
              onSelected: onLocaleChanged,
              tooltip: '',
              position: PopupMenuPosition.over,
              itemBuilder: (context) => [
                for (final option in i18n.availableLocales())
                  CheckedPopupMenuItem(value: option, checked: option == locale, child: Text(i18n.nativeName(option))),
              ],
              child: Container(
                height: side,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(color: palette.surface, borderRadius: BorderRadius.circular(radius)),
                child: Row(
                  children: [
                    Icon(Icons.language, size: 15, color: palette.textMuted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        i18n.nativeName(locale),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: palette.text),
                      ),
                    ),
                    Icon(Icons.expand_more, size: 16, color: palette.textMuted),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox.square(
          dimension: side,
          child: IconButton(
            onPressed: onToggleTheme,
            tooltip: dark ? l10n.topBarSwitchToLight : l10n.topBarSwitchToDark,
            padding: EdgeInsets.zero,
            iconSize: 16,
            style: IconButton.styleFrom(backgroundColor: palette.surface, hoverColor: palette.surfaceHover),
            icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
        ),
      ],
    );
  }
}

/// Pill-shaped search box with its shortcut hint, or a clear button while searching.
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
    final palette = Palette.of(context);
    final l10n = AppLocalizations.of(context);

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
                hintText: l10n.topBarSearchHint,
                hintStyle: TextStyle(fontSize: 14, color: palette.textMuted),
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => value.text.isEmpty
                ? Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(color: palette.surfaceHover, borderRadius: BorderRadius.circular(5)),
                    child: Text(shortcutLabel, style: TextStyle(fontSize: 11, color: palette.textMuted)),
                  )
                : IconButton(
                    onPressed: controller.clear,
                    tooltip: l10n.topBarClearSearch,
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

/// Mute toggle, volume slider and volume percentage.
class VolumeControls extends StatelessWidget {
  /// Creates the controls of [audio].
  const VolumeControls({super.key, required this.audio});

  /// Engine whose volume is shown and changed.
  final AudioEngine audio;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final l10n = AppLocalizations.of(context);
    final muted = audio.isMuted;
    final volume = audio.volume;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: () => audio.setMuted(!muted),
          tooltip: muted ? l10n.topBarUnmute : l10n.topBarMute,
          iconSize: 18,
          icon: Icon(muted || volume == 0 ? Icons.volume_off_outlined : Icons.volume_up_outlined),
        ),
        SizedBox(
          width: 90,
          child: Slider(value: volume, onChanged: muted ? null : audio.setVolume),
        ),
        SizedBox(
          width: 40,
          child: Text(
            '${(volume * 100).round()}%',
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 11, color: palette.textMuted),
          ),
        ),
      ],
    );
  }
}

/// Title above the grid: the category name (or "Search results") and the sound count.
class GridHeading extends StatelessWidget {
  /// Creates the heading [title] followed by the number of sounds, [count].
  const GridHeading({super.key, required this.title, required this.count});

  /// Category name or search heading.
  final String title;

  /// Number of pads shown.
  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: semibold(20, color: palette.text),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            AppLocalizations.of(context).gridSoundCount(count),
            style: TextStyle(fontSize: 12, color: palette.textMuted),
          ),
        ],
      ),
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
            tooltip: AppLocalizations.of(context).errorsDismiss,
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
    final l10n = AppLocalizations.of(context);
    final name = sound?.name ?? l10n.playbackUnknownSound;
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
            message: l10n.playbackStopHint,
            child: FilledButton.icon(
              onPressed: onStop,
              icon: const Icon(Icons.stop_rounded, size: 18),
              label: Text(l10n.playbackStop),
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
