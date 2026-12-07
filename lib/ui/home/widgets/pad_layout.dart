/// Layout math of the pad grid: the comfortable pad side, fitting whole columns, decoding covers small.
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
