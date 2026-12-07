/// The dialog asking for a pad's cover image.
library;

import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/library/covers.dart';
import '../../../data/services/library_scanner.dart';
import '../../core/localization/i18n.dart';
import '../../core/themes/theme.dart';
import '../../core/widgets/field_decoration.dart';

final Logger _log = Logger('dialogs');

/// Asks for a cover image: a pasted web address or file path, or a file picked through the folder button.
/// Pops the [CoverSource], or nothing when cancelled.
class CoverDialog extends StatefulWidget {
  /// Creates the dialog with an empty field.
  const CoverDialog({super.key});

  @override
  State<CoverDialog> createState() => _CoverDialogState();
}

class _CoverDialogState extends State<CoverDialog> {
  final TextEditingController _text = TextEditingController();

  /// Why the file picker failed to open, from the system; unformatted, so it follows language changes.
  String? _pickerError;

  /// The typed or picked source when it can be used.
  CoverSource? get _source => parseCoverSource(_text.text);

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (_source case final source?) Navigator.of(context).pop(source);
  }

  /// Shows the system file picker and puts the chosen image's path in the field.
  Future<void> _browse() async {
    final t = context.t;
    setState(() => _pickerError = null);
    try {
      final file = await openFile(
        acceptedTypeGroups: [XTypeGroup(label: t.cover.imageFiles, extensions: supportedImageExtensions.toList())],
      );
      if (file != null) _text.text = file.path;
    } on Object catch (err, stack) {
      _log.severe('Failed to open the file picker', err, stack);
      if (mounted) setState(() => _pickerError = '$err');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final palette = Palette.of(context);
    return AlertDialog(
      title: Text(t.cover.title),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _text,
              autofocus: true,
              keyboardType: TextInputType.url,
              onSubmitted: (_) => _submit(),
              style: TextStyle(fontSize: 14, color: palette.text),
              decoration: fieldDecoration(palette).copyWith(
                hintText: t.cover.fieldHint,
                hintStyle: TextStyle(fontSize: 14, color: palette.textMuted),
                suffixIcon: IconButton(
                  onPressed: () => unawaited(_browse()),
                  tooltip: t.cover.browse,
                  icon: const Icon(Icons.folder_open_outlined, size: 18),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.cover.formatsHint(maxMb: maxCoverBytes ~/ (1024 * 1024)),
              style: TextStyle(fontSize: 12, color: palette.textMuted),
            ),
            if (_pickerError case final error?) ...[
              const SizedBox(height: 6),
              Text(
                t.errors.filePickerFailed(error: error),
                style: TextStyle(fontSize: 12, color: palette.danger),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.cover.cancel)),
        FilledButton(onPressed: _source == null ? null : _submit, child: Text(t.cover.confirm)),
      ],
    );
  }
}
