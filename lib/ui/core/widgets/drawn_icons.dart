/// Icons drawn on a canvas: the wave of placeholder pads and the app name, play and stop.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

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
