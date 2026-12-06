/// Settings: the interface language and theme ([SettingsController]) and the page that edits them
/// ([SettingsPage]).
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'folders.dart' as folders;
import 'i18n.dart' as i18n;
import 'preferences.dart';
import 'theme.dart';

final Logger _log = Logger('settings');

/// Width the settings content is centered in.
const double _contentWidth = 560;

/// The interface language and theme, saved through [Preferences] as soon as they change.
///
/// Shared by the app root, which applies them, and [SettingsPage], which edits them, so the page stays current
/// while it is open.
class SettingsController extends ChangeNotifier {
  /// Creates the controller with [locale] and [themeMode], saving later changes to [preferences].
  SettingsController({required this._preferences, required this._locale, required this._themeMode});

  /// Creates the controller from the values saved in [preferences]. Without them, the language is the first of
  /// the operating system's [systemLocales] that is shipped and the theme follows the system.
  factory SettingsController.load(Preferences preferences, List<Locale> systemLocales) {
    final available = i18n.availableLocales();
    return SettingsController(
      preferences: preferences,
      locale: i18n.parseLocale(available, preferences.language) ?? i18n.detect(available, systemLocales),
      themeMode: preferences.themeMode ?? ThemeMode.system,
    );
  }

  final Preferences _preferences;
  Locale _locale;
  ThemeMode _themeMode;

  /// Interface language.
  Locale get locale => _locale;

  /// Theme: light, dark or the operating system's.
  ThemeMode get themeMode => _themeMode;

  /// Switches the interface to [locale] and saves it.
  void setLocale(Locale locale) {
    if (locale == _locale) return;
    _locale = locale;
    _changed();
  }

  /// Switches the theme to [mode] and saves it.
  void setThemeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    _changed();
  }

  void _changed() {
    notifyListeners();
    // Preferences.save logs its own failures: an unsaved preference only matters at the next start.
    unawaited(_preferences.save(locale: _locale, themeMode: _themeMode));
  }
}

/// Full-window page with the language, the theme and where the sounds come from. `Esc` closes it.
class SettingsPage extends StatelessWidget {
  /// Creates the page editing [settings], showing [soundsDir] as the library folder.
  const SettingsPage({
    super.key,
    required this.settings,
    required this.soundsDir,
    this.openFolder = folders.openFolder,
  });

  /// Language and theme being edited.
  final SettingsController settings;

  /// Absolute path of the sounds library.
  final Directory soundsDir;

  /// Shows a folder in the system file manager; [folders.openFolder] unless replaced, as in tests.
  final Future<void> Function(String path) openFolder;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final l10n = AppLocalizations.of(context);

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: ListenableBuilder(
              listenable: settings,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                children: [
                  _Centered(
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          tooltip: l10n.settingsBack,
                          icon: const Icon(Icons.arrow_back),
                        ),
                        const SizedBox(width: 6),
                        Text(l10n.settingsTitle, style: semibold(20, color: palette.text)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Section(
                    title: l10n.settingsAppearance,
                    children: [
                      _Field(
                        label: l10n.settingsTheme,
                        child: _ThemePicker(value: settings.themeMode, onChanged: settings.setThemeMode),
                      ),
                    ],
                  ),
                  _Section(
                    title: l10n.settingsLanguage,
                    children: [
                      for (final locale in i18n.availableLocales())
                        _Choice(
                          label: i18n.nativeName(locale),
                          selected: locale == settings.locale,
                          onTap: () => settings.setLocale(locale),
                        ),
                    ],
                  ),
                  _Section(
                    title: l10n.settingsLibrary,
                    children: [
                      _Field(
                        label: l10n.settingsSoundsFolder,
                        child: _SoundsFolder(path: soundsDir.path, openFolder: openFolder),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The library path, a hint about its layout and a button that opens it in the file manager.
///
/// A failure to open it is logged and shown under the button, since the main window's status bar is hidden
/// behind this page.
class _SoundsFolder extends StatefulWidget {
  const _SoundsFolder({required this.path, required this.openFolder});

  final String path;
  final Future<void> Function(String path) openFolder;

  @override
  State<_SoundsFolder> createState() => _SoundsFolderState();
}

class _SoundsFolderState extends State<_SoundsFolder> {
  /// Why the last attempt to open the folder failed, from the operating system; unformatted, so the message
  /// follows language changes.
  String? _error;

  Future<void> _open() async {
    setState(() => _error = null);
    try {
      await widget.openFolder(widget.path);
    } on Object catch (err, stack) {
      _log.warning('Failed to open ${widget.path} in the file manager', err, stack);
      if (mounted) setState(() => _error = err is ProcessException ? err.message : '$err');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SelectableText(widget.path, style: TextStyle(fontSize: 13, color: palette.text)),
        const SizedBox(height: 4),
        Text(l10n.settingsSoundsFolderHint, style: TextStyle(fontSize: 12, color: palette.textMuted)),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => unawaited(_open()),
          icon: const Icon(Icons.folder_open_outlined, size: 16),
          label: Text(l10n.settingsOpenFolder),
          style: OutlinedButton.styleFrom(
            foregroundColor: palette.text,
            side: BorderSide(color: palette.border),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
          ),
        ),
        if (_error case final error?) ...[
          const SizedBox(height: 6),
          Text(l10n.errorsOpenFolderFailed(error), style: TextStyle(fontSize: 12, color: palette.danger)),
        ],
      ],
    );
  }
}

/// [child] centered in [_contentWidth].
class _Centered extends StatelessWidget {
  const _Centered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _contentWidth),
      child: child,
    ),
  );
}

/// A captioned card of settings rows.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return _Centered(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 6),
              child: Text(title, style: semibold(13, color: palette.textMuted)),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.panel,
                border: Border.all(color: palette.border),
                borderRadius: BorderRadius.circular(radiusCard),
              ),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A labeled setting: [label] on the left, its control on the right.
class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(label, style: TextStyle(fontSize: 14, color: Palette.of(context).text)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: child),
      ],
    ),
  );
}

/// System, light and dark, side by side.
class _ThemePicker extends StatelessWidget {
  const _ThemePicker({required this.value, required this.onChanged});

  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SegmentedButton<ThemeMode>(
        segments: [
          ButtonSegment(
            value: ThemeMode.system,
            icon: const Icon(Icons.brightness_auto_outlined, size: 16),
            label: Text(l10n.settingsThemeSystem),
          ),
          ButtonSegment(
            value: ThemeMode.light,
            icon: const Icon(Icons.light_mode_outlined, size: 16),
            label: Text(l10n.settingsThemeLight),
          ),
          ButtonSegment(
            value: ThemeMode.dark,
            icon: const Icon(Icons.dark_mode_outlined, size: 16),
            label: Text(l10n.settingsThemeDark),
          ),
        ],
        selected: {value},
        showSelectedIcon: false,
        onSelectionChanged: (selection) => onChanged(selection.first),
        style: SegmentedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius))),
      ),
    );
  }
}

/// One option of a single-choice list, checked when [selected].
class _Choice extends StatefulWidget {
  const _Choice({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_Choice> createState() => _ChoiceState();
}

class _ChoiceState extends State<_Choice> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: _hovered ? palette.surfaceHover : Colors.transparent,
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.label,
                    style: widget.selected
                        ? semibold(14, color: palette.text)
                        : TextStyle(fontSize: 14, color: palette.text),
                  ),
                ),
                if (widget.selected) Icon(Icons.check, size: 18, color: palette.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
