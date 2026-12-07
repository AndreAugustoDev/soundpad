import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soundpad/ui/core/themes/pad_colors.dart';

void main() {
  test('pad colors are stable per name and theme', () {
    expect(stableHash('airhorn'), stableHash('airhorn'));
    expect(stableHash(''), 0x811c9dc5);
    expect(padColors('airhorn', Brightness.dark), padColors('airhorn', Brightness.dark));
    expect(padColors('airhorn', Brightness.dark).fill, isNot(padColors('airhorn', Brightness.light).fill));
  });
}
