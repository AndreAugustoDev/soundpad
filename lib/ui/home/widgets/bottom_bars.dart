/// The bars along the bottom of the window: the status error and the sound playing.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/playback/audio_engine.dart';
import '../../../domain/models/sound_item.dart';
import '../../../utils/format.dart';
import '../../core/localization/i18n.dart';
import '../../core/themes/pad_colors.dart';
import '../../core/themes/theme.dart';
import '../../core/widgets/drawn_icons.dart';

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
                    if (position.total case final total?) Text(formatDuration(total), style: timeStyle),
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
