/// The dialog asking whether the library's contents move along to a new folder.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/localization/i18n.dart';
import '../../core/themes/theme.dart';

/// What to do with the current library's contents when switching to another folder.
enum LibrarySwitch {
  /// Move them into the new folder.
  move,

  /// Leave them where they are and only show the new folder.
  keep,
}

/// Asks whether the current library's contents follow it from [from] to [to]: pops a [LibrarySwitch], or `null`
/// when cancelled.
class MoveLibraryDialog extends StatelessWidget {
  /// Creates the dialog for a switch from the library [from] to the folder [to].
  const MoveLibraryDialog({super.key, required this.from, required this.to});

  /// Absolute path of the current library.
  final String from;

  /// Absolute path of the chosen folder.
  final String to;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final palette = Palette.of(context);
    final pathStyle = TextStyle(fontSize: 13, color: palette.text);
    final labelStyle = TextStyle(fontSize: 12, color: palette.textMuted);
    return AlertDialog(
      title: Text(t.moveLibrary.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.moveLibrary.body),
            const SizedBox(height: 12),
            Text(t.moveLibrary.from, style: labelStyle),
            SelectableText(from, style: pathStyle),
            const SizedBox(height: 8),
            Text(t.moveLibrary.to, style: labelStyle),
            SelectableText(to, style: pathStyle),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.moveLibrary.cancel)),
        TextButton(onPressed: () => Navigator.of(context).pop(LibrarySwitch.keep), child: Text(t.moveLibrary.keep)),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(LibrarySwitch.move),
          icon: const Icon(Icons.drive_file_move_outlined, size: 18),
          label: Text(t.moveLibrary.move),
        ),
      ],
    );
  }
}
