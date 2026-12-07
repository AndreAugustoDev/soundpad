/// The dialog confirming that a sound file is deleted for good.
library;

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../core/localization/i18n.dart';
import '../../core/themes/theme.dart';

/// Asks to confirm deleting the sound file at [path] for good. Pops `true` when the user confirms.
class DeleteDialog extends StatelessWidget {
  /// Creates the dialog for the file at [path].
  const DeleteDialog({super.key, required this.path});

  /// Audio file to delete.
  final String path;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final palette = Palette.of(context);
    return AlertDialog(
      title: Text(t.delete.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.delete.body(fileName: p.basename(path))),
            const SizedBox(height: 4),
            Text(t.delete.irreversible, style: TextStyle(color: palette.textMuted)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(t.delete.cancel)),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.delete_outline, size: 18),
          label: Text(t.delete.confirm),
          style: FilledButton.styleFrom(backgroundColor: palette.danger, foregroundColor: Colors.white),
        ),
      ],
    );
  }
}
