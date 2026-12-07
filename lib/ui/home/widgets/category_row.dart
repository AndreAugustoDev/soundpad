/// A category of the sidebar: its folder icon, name and number of sounds.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/themes/theme.dart';
import 'sound_pad.dart';

/// One category of the sidebar: folder icon, name and sound count, highlighted when selected.
class CategoryRow extends StatefulWidget {
  /// Creates the row of category [name] holding [count] sounds.
  const CategoryRow({super.key, required this.name, required this.count, required this.selected, required this.onTap});

  /// Category name.
  final String name;

  /// Number of sounds in the category.
  final int count;

  /// Whether this category's pads are shown.
  final bool selected;

  /// Called when the row is clicked.
  final VoidCallback onTap;

  @override
  State<CategoryRow> createState() => _CategoryRowState();
}

class _CategoryRowState extends State<CategoryRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final selected = widget.selected;

    return Semantics(
      button: true,
      selected: selected,
      label: widget.name,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: _hovered ? 1 : 0),
            duration: hoverFade,
            builder: (context, hover, _) {
              final fill = selected ? palette.accent.withValues(alpha: 0.16) : palette.surface.withValues(alpha: hover);
              final textColor = selected
                  ? palette.text
                  : Color.lerp(palette.textMuted, palette.text, hover) ?? palette.text;
              return Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(radius)),
                child: Row(
                  children: [
                    Icon(selected ? Icons.folder : Icons.folder_outlined, size: 15, color: textColor),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        widget.name,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: selected
                            ? semibold(13.5, color: textColor)
                            : TextStyle(fontSize: 13.5, color: textColor),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${widget.count}',
                      style: TextStyle(fontSize: 11, color: selected ? palette.accent : palette.textMuted),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
