/// The dialog asking for a sound's new name.
library;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/names.dart';
import '../../core/localization/i18n.dart';
import '../../core/themes/theme.dart';
import '../../core/widgets/field_decoration.dart';

/// Asks for a sound's new name, without its [extension], which is shown but kept. Pops the name, or nothing
/// when cancelled or unchanged.
class RenameDialog extends StatefulWidget {
  /// Creates the dialog for the sound called [name], whose file ends in [extension].
  const RenameDialog({super.key, required this.name, required this.extension});

  /// The current name, selected for replacement.
  final String name;

  /// The file's extension with its dot, such as `.mp3`.
  final String extension;

  @override
  State<RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<RenameDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.name)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.name.length);

  String get _name => _text.text.trim();

  bool get _valid => isValidSoundName(_name);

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
    if (!_valid) return;
    Navigator.of(context).pop(_name == widget.name ? null : _name);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final palette = Palette.of(context);
    return AlertDialog(
      title: Text(t.rename.title),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _text,
              autofocus: true,
              onSubmitted: (_) => _submit(),
              style: TextStyle(fontSize: 14, color: palette.text),
              decoration: fieldDecoration(palette).copyWith(
                suffixText: widget.extension,
                suffixStyle: TextStyle(fontSize: 14, color: palette.textMuted),
              ),
            ),
            if (!_valid && _text.text.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                t.rename.invalid(characters: forbiddenNameCharacters.split('').join(' ')),
                style: TextStyle(fontSize: 12, color: palette.danger),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.rename.cancel)),
        FilledButton(onPressed: _valid ? _submit : null, child: Text(t.rename.confirm)),
      ],
    );
  }
}
