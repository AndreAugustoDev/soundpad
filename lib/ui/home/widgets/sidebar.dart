/// The sidebar: the app name, the settings button and the categories.
library;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/category_tab.dart';
import '../../core/localization/i18n.dart';
import '../../core/themes/theme.dart';
import '../../core/widgets/drawn_icons.dart';
import 'category_row.dart';

/// Width of the category sidebar.
const double sidebarWidth = 204;

/// Left sidebar: app title with the settings button beside it, then the category list.
class Sidebar extends StatelessWidget {
  /// Creates the sidebar listing [categories], with [selected] highlighted unless [searching].
  const Sidebar({
    super.key,
    required this.categories,
    required this.selected,
    required this.searching,
    required this.onSelect,
    required this.onOpenSettings,
    required this.settingsShortcutLabel,
  });

  /// Categories to list. The list is left out when the only one is the root category.
  final List<CategoryTab> categories;

  /// Index of the selected category.
  final int selected;

  /// Whether a search is active; no category is highlighted then.
  final bool searching;

  /// Called with the index of a clicked category.
  final ValueChanged<int> onSelect;

  /// Called when the user clicks the settings button.
  final VoidCallback onOpenSettings;

  /// Shortcut that opens the settings, shown in the icon button's tooltip, e.g. `Ctrl+,`.
  final String settingsShortcutLabel;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final t = context.t;
    final onlyRoot = categories.length == 1 && categories.first.isRoot;

    return Container(
      width: sidebarWidth,
      decoration: BoxDecoration(
        color: palette.panel,
        border: Border(right: BorderSide(color: palette.border)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SizedBox(width: 6),
              WaveIcon(size: 20, color: palette.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Soundpad', style: semibold(16, color: palette.text)),
              ),
              IconButton(
                onPressed: onOpenSettings,
                tooltip: '${t.sidebar.settings} ($settingsShortcutLabel)',
                iconSize: 20,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // A library of loose files only has nothing to choose between.
          if (!onlyRoot)
            Padding(
              padding: const EdgeInsets.only(left: 9, bottom: 4),
              child: Text(t.sidebar.categories, style: TextStyle(fontSize: 11, color: palette.textMuted)),
            ),
          Expanded(
            child: onlyRoot
                ? const SizedBox.shrink()
                : ListView.separated(
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 2),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return CategoryRow(
                        key: ValueKey(category.name),
                        name: category.isRoot ? t.sidebar.rootCategory : category.name,
                        count: category.sounds.length,
                        selected: !searching && selected == index,
                        onTap: () => onSelect(index),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
