/// The dialogs of a pad's context menu (setting a cover, renaming, recording a shortcut and confirming a delete)
/// and of the settings page (moving the library).
///
/// Each pops its answer and leaves acting on it to the caller.
library;

import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../data/repositories/library/covers.dart';
import '../data/repositories/shortcuts/hotkey_bindings.dart';
import '../data/repositories/shortcuts/shortcuts_file.dart';
import '../data/services/library_scanner.dart';
import '../domain/models/names.dart';
import '../domain/models/shortcut.dart';
import 'i18n.dart';
import 'theme.dart';

final Logger _log = Logger('dialogs');

/// The text fields of the dialogs: dense, filled with the palette's surface, outlined in its border color.
InputDecoration _fieldDecoration(Palette palette) {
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
              decoration: _fieldDecoration(palette).copyWith(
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
              decoration: _fieldDecoration(palette).copyWith(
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

/// Records a key combination for the sound at [path]. Pops `(shortcut: ..)` with the new combination, or with
/// `null` to remove the current one; pops nothing when cancelled.
class ShortcutDialog extends StatefulWidget {
  /// Creates the dialog for the sound at [path], showing what [bindings] hold.
  const ShortcutDialog({super.key, required this.path, required this.bindings});

  /// Audio file the shortcut is for.
  final String path;

  /// Current bindings, to show the sound's shortcut and the one another sound already uses.
  final HotkeyBindings bindings;

  @override
  State<ShortcutDialog> createState() => _ShortcutDialogState();
}

class _ShortcutDialogState extends State<ShortcutDialog> {
  final FocusNode _focus = FocusNode(debugLabel: 'shortcut');
  late final Shortcut? _current = widget.bindings.shortcutOf(widget.path);
  late Shortcut? _recorded = _current;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  bool get _canSave {
    final recorded = _recorded;
    return recorded != null && recorded.isAllowed && recorded != _current;
  }

  /// Records the combination pressed; `Esc` alone still closes the dialog.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    final pressed = Shortcut.fromKeyEvent(event, keyboard);
    if (pressed == null) {
      return event is KeyDownEvent && event.physicalKey != PhysicalKeyboardKey.escape
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    if (pressed == const Shortcut('Escape')) return KeyEventResult.ignored;
    setState(() => _recorded = pressed);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final palette = Palette.of(context);
    final platform = defaultTargetPlatform;
    final meta = metaKeyName(platform);
    final recorded = _recorded;
    final owner = recorded == null ? null : widget.bindings.ownerOf(recorded);
    final ownedElsewhere =
        owner != null && owner.toLowerCase() != libraryKey(widget.bindings.library, widget.path).toLowerCase();

    return AlertDialog(
      title: Text(t.shortcut.title(name: p.basenameWithoutExtension(widget.path))),
      content: SizedBox(
        width: 420,
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: palette.accent),
                ),
                child: Text(
                  recorded?.label(platform) ?? t.shortcut.prompt,
                  style: recorded == null
                      ? TextStyle(fontSize: 14, color: palette.textMuted)
                      : semibold(18, color: palette.text),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t.shortcut.hint(meta: meta),
                style: TextStyle(fontSize: 12, color: palette.textMuted),
              ),
              if (recorded != null && !recorded.isAllowed) ...[
                const SizedBox(height: 6),
                Text(
                  t.shortcut.needsModifier(meta: meta),
                  style: TextStyle(fontSize: 12, color: palette.danger),
                ),
              ] else if (ownedElsewhere) ...[
                const SizedBox(height: 6),
                Text(
                  t.shortcut.taken(name: p.basenameWithoutExtension(owner)),
                  style: TextStyle(fontSize: 12, color: palette.warning),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (_current != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop((shortcut: null)),
            style: TextButton.styleFrom(foregroundColor: palette.danger),
            child: Text(t.shortcut.remove),
          ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.shortcut.cancel)),
        FilledButton(
          onPressed: _canSave ? () => Navigator.of(context).pop((shortcut: recorded)) : null,
          child: Text(t.shortcut.confirm),
        ),
      ],
    );
  }
}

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
