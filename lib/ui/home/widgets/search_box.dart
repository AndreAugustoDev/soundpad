/// The search field above the pads.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/localization/i18n.dart';
import '../../core/themes/theme.dart';

/// Height of the search box.
const double _searchHeight = 34;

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
