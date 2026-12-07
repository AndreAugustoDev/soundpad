/// The look of the text fields in dialogs.
library;

import 'package:material_ui/material_ui.dart';

import '../themes/theme.dart';

/// The text fields of the dialogs: dense, filled with the palette's surface, outlined in its border color.
InputDecoration fieldDecoration(Palette palette) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: BorderSide(color: palette.border),
  );
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: palette.surface,
    border: border,
    enabledBorder: border,
  );
}
