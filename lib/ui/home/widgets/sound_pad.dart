/// The square sound pad and the decoding of its cover.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/playback/audio_engine.dart';
import '../../../domain/models/sound_item.dart';
import '../../../utils/format.dart';
import '../../core/themes/pad_colors.dart';
import '../../core/themes/theme.dart';
import '../../core/widgets/drawn_icons.dart';
import '../../core/widgets/marquee.dart';
import 'pad_layout.dart';

/// Time the hover highlight of a pad or row takes to fade in or out.
const Duration hoverFade = Duration(milliseconds: 120);

/// Height of the progress strip along the bottom of the playing pad.
const double progressHeight = 4;

/// A square sound pad drawn as a rounded card.
///
/// Layers: cover image or hashed color → hover/press tint → center icon (wave at rest on placeholders, play
/// on hover, stop and elapsed time while playing; a dark round badge behind it on covers) → title scrim
/// (covers only) → title (truncated, or a marquee while hovered or playing) → progress strip (while
/// playing) → border (the palette's accent while playing).
class SoundPad extends StatefulWidget {
  /// Creates the pad of [sound] with a side of [side] logical pixels.
  const SoundPad({
    super.key,
    required this.sound,
    required this.side,
    required this.isPlaying,
    required this.progress,
    required this.onTap,
    required this.onContextMenu,
    this.coverRevision = 0,
    this.shortcut,
    this.shortcutFailed = false,
  });

  /// The sound this pad plays.
  final SoundItem sound;

  /// Width and height of the pad.
  final double side;

  /// Whether this pad's sound is the active track.
  final bool isPlaying;

  /// Position of the active track; read only while [isPlaying].
  final ValueListenable<PlaybackPosition?> progress;

  /// Called on a primary click.
  final VoidCallback onTap;

  /// Called on a secondary click with its global position.
  final ValueChanged<Offset> onContextMenu;

  /// Changes when the app replaces covers, so the image reloads even if its path stayed the same.
  final int coverRevision;

  /// The keyboard shortcut bound to the sound, shown in a corner; `null` when it has none.
  final String? shortcut;

  /// Whether the system refused [shortcut], so pressing it does nothing.
  final bool shortcutFailed;

  @override
  State<SoundPad> createState() => _SoundPadState();
}

class _SoundPadState extends State<SoundPad> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final brightness = Theme.of(context).brightness;
    final sound = widget.sound;
    final colors = padColors(sound.name, brightness);
    final hasCover = sound.imagePath != null;
    final titleStyle = TextStyle(
      fontFamily: fontFamily,
      fontSize: padTitleSize,
      height: 1.2,
      color: hasCover ? Colors.white : palette.text,
    );
    final textHeight = MediaQuery.textScalerOf(context).scale(padTitleSize) * 1.2;
    final titleBand = textHeight + 14;
    const borderRadius = BorderRadius.all(Radius.circular(radiusCard));
    final placeholder = ColoredBox(color: colors.fill);

    final background = switch (sound.imagePath) {
      final imagePath? => Image(
        image: CoverImage(
          imagePath,
          (widget.side * MediaQuery.devicePixelRatioOf(context)).round(),
          revision: widget.coverRevision,
        ),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => placeholder,
      ),
      null => placeholder,
    };

    return Semantics(
      button: true,
      label: sound.name,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onSecondaryTapUp: (details) => widget.onContextMenu(details.globalPosition),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: _hovered ? 1 : 0),
            duration: hoverFade,
            builder: (context, hover, _) {
              final tint = _pressed
                  ? Colors.black.withValues(alpha: 50 / 255)
                  : brightness == Brightness.dark || hasCover
                  ? Colors.white.withValues(alpha: hover * 16 / 255)
                  : Colors.black.withValues(alpha: hover * 10 / 255);
              final iconColor = hasCover ? Colors.white : colors.icon;
              final border = widget.isPlaying
                  ? Border.all(color: palette.accent, width: 2)
                  : Border.all(color: Color.lerp(palette.border, iconColor, hover * 0.8) ?? palette.border);
              Widget iconLayer(PlaybackPosition? position) => CustomPaint(
                painter: _PadIconPainter(
                  isPlaying: widget.isPlaying,
                  position: position,
                  hover: hover,
                  hasCover: hasCover,
                  iconColor: iconColor,
                  accent: palette.accent,
                  titleBand: titleBand,
                ),
              );

              return SizedBox.square(
                dimension: widget.side,
                child: ClipRRect(
                  borderRadius: borderRadius,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: palette.surface),
                      background,
                      ColoredBox(color: tint),
                      // Only the playing pad listens to the position ticks.
                      if (widget.isPlaying)
                        ValueListenableBuilder<PlaybackPosition?>(
                          valueListenable: widget.progress,
                          builder: (context, position, _) => iconLayer(position),
                        )
                      else
                        iconLayer(null),
                      if (hasCover)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: titleBand,
                          child: ColoredBox(color: Colors.black.withValues(alpha: 150 / 255)),
                        ),
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 8 + (widget.isPlaying ? progressHeight : 0),
                        child: Marquee(
                          text: sound.name,
                          style: titleStyle,
                          width: widget.side - 20,
                          active: _hovered || widget.isPlaying,
                        ),
                      ),
                      if (widget.isPlaying)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: progressHeight,
                          child: ValueListenableBuilder<PlaybackPosition?>(
                            valueListenable: widget.progress,
                            builder: (context, position, _) {
                              final fraction = position == null
                                  ? null
                                  : progressFraction(position.elapsed, position.total);
                              return FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: fraction ?? 0,
                                child: ColoredBox(color: palette.accent),
                              );
                            },
                          ),
                        ),
                      if (widget.shortcut case final shortcut?)
                        Positioned(
                          top: 6,
                          right: 6,
                          left: 6,
                          child: Align(
                            alignment: Alignment.topRight,
                            child: _ShortcutChip(label: shortcut, failed: widget.shortcutFailed, onCover: hasCover),
                          ),
                        ),
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(borderRadius: borderRadius, border: border),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The cover image at [path], decoded just large enough to fill a square pad of [side] physical pixels with
/// [BoxFit.cover], whatever its aspect ratio: its shorter side becomes [side] ([coverDecodeSize]). [revision]
/// changes when the app rewrites the file, so the new picture is decoded again.
@immutable
class CoverImage extends ImageProvider<CoverImage> {
  /// Creates the provider of the image at [path] for a pad of [side] physical pixels.
  const CoverImage(this.path, this.side, {this.revision = 0});

  /// Path of the image file.
  final String path;

  /// Side of the pad, in physical pixels.
  final int side;

  /// Bumped when the file was replaced under the same name.
  final int revision;

  @override
  Future<CoverImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(CoverImage key, ImageDecoderCallback decode) => MultiFrameImageStreamCompleter(
    codec: _decode(key, decode),
    scale: 1,
    debugLabel: key.path,
    informationCollector: () => [ErrorDescription('Path: ${key.path}')],
  );

  static Future<ui.Codec> _decode(CoverImage key, ImageDecoderCallback decode) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(key.path);
    if (buffer.length == 0) {
      // As FileImage does: an empty file may still be being written, so it must not stay cached.
      buffer.dispose();
      PaintingBinding.instance.imageCache.evict(key);
      throw StateError('${key.path} is empty and cannot be loaded as an image.');
    }
    return decode(
      buffer,
      getTargetSize: (width, height) {
        final target = coverDecodeSize(width, height, key.side);
        return ui.TargetImageSize(width: target.width, height: target.height);
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CoverImage && other.path == path && other.side == side && other.revision == revision;

  @override
  int get hashCode => Object.hash(path, side, revision);

  @override
  String toString() => 'CoverImage($path, $side px, revision $revision)';
}

/// The keys of a pad's shortcut, in a small rounded label; struck through in the danger color when the system
/// refused them.
class _ShortcutChip extends StatelessWidget {
  const _ShortcutChip({required this.label, required this.failed, required this.onCover});

  final String label;
  final bool failed;
  final bool onCover;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final color = failed ? palette.danger : (onCover ? Colors.white : palette.textMuted);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: onCover ? Colors.black.withValues(alpha: 150 / 255) : palette.panel.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            color: color,
            decoration: failed ? TextDecoration.lineThrough : null,
            decorationColor: color,
          ),
        ),
      ),
    );
  }
}

/// Paints the center icon of a pad: badge, wave, play, or stop with the elapsed time.
class _PadIconPainter extends CustomPainter {
  _PadIconPainter({
    required this.isPlaying,
    required this.position,
    required this.hover,
    required this.hasCover,
    required this.iconColor,
    required this.accent,
    required this.titleBand,
  });

  final bool isPlaying;
  final PlaybackPosition? position;
  final double hover;
  final bool hasCover;
  final Color iconColor;
  final Color accent;
  final double titleBand;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero) - Offset(0, titleBand * 0.35);
    final iconSide = (size.width * 0.2).clamp(20.0, 34.0);

    // Covers get a dark round badge behind the icon so it stays readable on any picture.
    if (hasCover && (isPlaying || hover > 0)) {
      final alpha = isPlaying ? 1.0 : hover;
      canvas.drawCircle(center, iconSide * 0.95, Paint()..color = Colors.black.withValues(alpha: alpha * 150 / 255));
    }

    if (isPlaying) {
      final time = switch (position) {
        final position? => formatPosition(position.elapsed, position.total),
        null => null,
      };
      final showTime = time != null && !hasCover;
      final iconCenter = showTime ? center - Offset(0, iconSide * 0.35) : center;
      paintStopIcon(canvas, iconCenter, iconSide * 0.7, accent);
      if (showTime) {
        final painter = TextPainter(
          text: TextSpan(
            text: time,
            style: TextStyle(fontFamily: fontFamily, fontSize: 11, color: accent),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();
        painter.paint(canvas, iconCenter + Offset(-painter.width / 2, iconSide * 0.6));
        painter.dispose();
      }
    } else if (hover > 0) {
      paintPlayIcon(canvas, center, iconSide * 0.75, iconColor.withValues(alpha: math.max(hover, 0.3)));
    } else if (!hasCover) {
      paintWave(canvas, center, iconSide * 1.1, iconColor);
    }
  }

  @override
  bool shouldRepaint(_PadIconPainter old) =>
      old.isPlaying != isPlaying ||
      old.position != position ||
      old.hover != hover ||
      old.hasCover != hasCover ||
      old.iconColor != iconColor ||
      old.accent != accent ||
      old.titleBand != titleBand;
}
