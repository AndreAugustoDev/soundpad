/// Stateless layout math, formatting helpers, hashed pad colors and the drawn icons.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Smallest side a pad may shrink to when fitting the grid to the window.
const double minPadSide = 110;

/// Largest side a pad may grow to when fitting the grid to the window.
const double maxPadSide = 190;

/// Gap between pads, both horizontally and vertically.
const double padSpacing = 10;

/// Size of pad titles.
const double padTitleSize = 12.5;

/// A comfortable square pad side from the average [titleWidths], clamped to `minPadSide..maxPadSide`.
double comfortableSide(Iterable<double> titleWidths) {
  if (titleWidths.isEmpty) return minPadSide;
  final average = titleWidths.reduce((a, b) => a + b) / titleWidths.length;
  return (average * 1.25 + 24).clamp(minPadSide, maxPadSide);
}

/// Measures the width of [titles] laid out on one line in [style] and returns [comfortableSide] of them.
double calculateComfortableSide(Iterable<String> titles, TextStyle style, TextScaler scaler) {
  final painter = TextPainter(textDirection: TextDirection.ltr, maxLines: 1, textScaler: scaler);
  final widths = [
    for (final title in titles)
      (painter
            ..text = TextSpan(text: title, style: style)
            ..layout())
          .width,
  ];
  painter.dispose();
  return comfortableSide(widths);
}

/// Columns and pad side so a whole number of square pads near [preferredSide] fills [availableWidth].
///
/// Stretching the pads removes the ragged gap on the right edge of the grid.
({int columns, double side}) fitSquareToWidth(double preferredSide, double availableWidth) {
  final columns = math.max(1, ((availableWidth + padSpacing) / (preferredSide + padSpacing)).floor());
  final side = math.max((availableWidth + padSpacing) / columns - padSpacing, math.min(minPadSide, availableWidth));
  return (columns: columns, side: side);
}

/// The size to decode a [width] × [height] image at so it covers a square of [side] pixels without being
/// scaled up: its shorter side becomes [side], keeping the aspect ratio. An image already that small, or smaller,
/// keeps its own size.
({int width, int height}) coverDecodeSize(int width, int height, int side) {
  final shorter = math.min(width, height);
  if (shorter <= side || shorter <= 0) return (width: width, height: height);
  final scale = side / shorter;
  return (width: math.max(1, (width * scale).round()), height: math.max(1, (height * scale).round()));
}

/// Formats a duration as `m:ss`.
String formatDuration(Duration duration) {
  final seconds = duration.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// Formats a playback position as `m:ss / m:ss`, or `m:ss` when the length is unknown.
String formatPosition(Duration elapsed, Duration? total) =>
    total == null ? formatDuration(elapsed) : '${formatDuration(elapsed)} / ${formatDuration(total)}';

/// Fraction of the track already played, if its length is known.
double? progressFraction(Duration elapsed, Duration? total) {
  if (total == null || total == Duration.zero) return null;
  return (elapsed.inMicroseconds / total.inMicroseconds).clamp(0.0, 1.0);
}

/// 32-bit FNV-1a hash of [text]'s UTF-16 code units: stable across runs and platforms.
int stableHash(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash;
}

/// Colors of a pad without a cover, derived from a hash of the sound's name.
typedef PadColors = ({Color fill, Color icon});

/// Derives the [PadColors] of a sound for the light or dark theme. Each name keeps its color across runs.
PadColors padColors(String name, Brightness brightness) {
  final hue = (stableHash(name) % 360).toDouble();
  // HSVColor works on sRGB components, so saturation and value behave perceptually.
  Color color(double s, double v) => HSVColor.fromAHSV(1, hue, s, v).toColor();
  return brightness == Brightness.dark
      ? (fill: color(0.58, 0.32), icon: color(0.42, 0.95))
      : (fill: color(0.22, 0.96), icon: color(0.62, 0.62));
}

/// Paints one period of a sine wave, the placeholder icon of a pad, centered on [center].
void paintWave(Canvas canvas, Offset center, double width, Color color) {
  const segments = 32;
  final amplitude = width * 0.24;
  final path = Path();
  for (var i = 0; i <= segments; i++) {
    final t = i / segments;
    final point = Offset(center.dx - width / 2 + t * width, center.dy - amplitude * math.sin(t * 2 * math.pi));
    i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
  }
  canvas.drawPath(
    path,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(width * 0.075, 1.5)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
}

/// Paints a "play" triangle of height [side], centered on [center] (shifted right so it looks centered).
void paintPlayIcon(Canvas canvas, Offset center, double side, Color color) {
  final half = side / 2;
  final shift = side * 0.1;
  final path = Path()
    ..moveTo(center.dx - half * 0.8 + shift, center.dy - half)
    ..lineTo(center.dx + half * 0.9 + shift, center.dy)
    ..lineTo(center.dx - half * 0.8 + shift, center.dy + half)
    ..close();
  canvas.drawPath(path, Paint()..color = color);
}

/// Paints a rounded "stop" square of side [side], centered on [center].
void paintStopIcon(Canvas canvas, Offset center, double side, Color color) {
  final rect = Rect.fromCenter(center: center, width: side, height: side);
  canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(side * 0.18)), Paint()..color = color);
}

/// A drawn [paintWave] icon of the given [size], for use in layouts.
class WaveIcon extends StatelessWidget {
  /// Creates a wave icon of [size] logical pixels in [color].
  const WaveIcon({super.key, required this.size, required this.color});

  /// Width and height of the icon box.
  final double size;

  /// Stroke color.
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _WavePainter(color));
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => paintWave(canvas, size.center(Offset.zero), size.width * 0.9, color);

  @override
  bool shouldRepaint(_WavePainter oldDelegate) => oldDelegate.color != color;
}
