/// The hashed colors of pads without a cover: each name keeps its color across runs.
library;

import 'package:material_ui/material_ui.dart';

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
