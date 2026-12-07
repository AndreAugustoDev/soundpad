/// The dialog recording a sound's keyboard shortcut.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../data/repositories/shortcuts/hotkey_bindings.dart';
import '../../../data/repositories/shortcuts/shortcuts_file.dart';
import '../../../domain/models/shortcut.dart';
import '../../core/localization/i18n.dart';
import '../../core/themes/theme.dart';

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
