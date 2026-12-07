/// Settings: the interface language, theme and audio output ([SettingsController]) and the page that edits
/// them ([SettingsPage]).
library;

import 'dart:async';
import 'dart:io';

import 'package:country_flags/country_flags.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

import 'audio.dart';
import 'folders.dart' as folders;
import 'i18n.dart' as i18n;
import 'preferences.dart';
import 'theme.dart';

final Logger _log = Logger('settings');

/// Width the settings content is centered in.
const double _contentWidth = 560;

/// The interface language, theme and audio output device, saved through [Preferences] as soon as they change.
///
/// Shared by the app root, which applies them, and [SettingsPage], which edits them, so the page stays current
/// while it is open. The output device is switched on [audio], which already plays through the saved one.
class SettingsController extends ChangeNotifier {
  /// Creates the controller with [locale] and [themeMode], saving later changes to [preferences]. The saved
  /// [outputDevice] is kept until another is chosen, even while it is not connected.
  SettingsController({
    required this._preferences,
    required this._locale,
    required this._themeMode,
    required this._audio,
    String? outputDevice,
  }) : _savedOutputDevice = outputDevice;

  /// Creates the controller from the values saved in [preferences]. Without them, the language is the first of
  /// the operating system's [systemLocales] that is shipped and the theme follows the system.
  factory SettingsController.load(Preferences preferences, List<Locale> systemLocales, AudioEngine audio) {
    final available = i18n.availableLocales();
    return SettingsController(
      preferences: preferences,
      locale: i18n.parseLocale(available, preferences.language) ?? i18n.detect(available, systemLocales),
      themeMode: preferences.themeMode ?? ThemeMode.system,
      audio: audio,
      outputDevice: preferences.outputDevice,
    );
  }

  final Preferences _preferences;
  final AudioEngine _audio;
  Locale _locale;
  ThemeMode _themeMode;
  String? _savedOutputDevice;

  /// Interface language.
  Locale get locale => _locale;

  /// Theme: light, dark or the operating system's.
  ThemeMode get themeMode => _themeMode;

  /// Name of the output device in use, or `null` while following the system default.
  String? get outputDevice => _audio.outputDevice;

  /// Names of the connected output devices, read again on every call.
  List<String> outputDevices() => _audio.outputDevices();

  /// Whether sounds also play on the system's default device while another output device is chosen.
  bool get monitoring => _audio.monitoring;

  /// Turns [monitoring] on or off and saves it.
  void setMonitoring(bool monitoring) {
    if (monitoring == _audio.monitoring) return;
    _audio.setMonitoring(monitoring);
    _changed();
  }

  /// Plays through the device called [name], or the system default when it is `null`, and saves the choice.
  ///
  /// Throws an [AudioDeviceException] when the switch fails; the saved choice is then left as it was.
  Future<void> setOutputDevice(String? name) async {
    await _audio.setOutputDevice(name);
    _savedOutputDevice = name;
    _changed();
  }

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
    unawaited(
      _preferences.save(
        locale: _locale,
        themeMode: _themeMode,
        outputDevice: _savedOutputDevice,
        monitoring: _audio.monitoring,
      ),
    );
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
    final t = context.t;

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
                          tooltip: t.settings.back,
                          icon: const Icon(Icons.arrow_back),
                        ),
                        const SizedBox(width: 6),
                        Text(t.settings.title, style: semibold(20, color: palette.text)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Section(
                    title: t.settings.appearance,
                    children: [
                      _Field(
                        label: t.settings.theme,
                        child: _ThemePicker(value: settings.themeMode, onChanged: settings.setThemeMode),
                      ),
                    ],
                  ),
                  _Section(
                    title: t.settings.audio,
                    children: [
                      _Field(
                        label: t.settings.outputDevice,
                        child: _OutputPicker(settings: settings),
                      ),
                      _Field(
                        label: t.settings.monitor,
                        child: _MonitorSwitch(settings: settings),
                      ),
                    ],
                  ),
                  _Section(
                    title: t.settings.language,
                    children: [
                      _Field(
                        label: t.settings.interfaceLanguage,
                        child: _LanguagePicker(value: settings.locale, onChanged: settings.setLocale),
                      ),
                    ],
                  ),
                  _Section(
                    title: t.settings.library,
                    children: [
                      _Field(
                        label: t.settings.soundsFolder,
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

/// The output device in use, with a menu of the connected ones read when it opens, and why a switch failed.
class _OutputPicker extends StatefulWidget {
  const _OutputPicker({required this.settings});

  final SettingsController settings;

  @override
  State<_OutputPicker> createState() => _OutputPickerState();
}

class _OutputPickerState extends State<_OutputPicker> {
  /// Why the last switch failed, from the audio backend; unformatted, so the message follows language changes.
  String? _error;

  Future<void> _select(String? name) async {
    setState(() => _error = null);
    try {
      await widget.settings.setOutputDevice(name);
    } on AudioDeviceException catch (err) {
      if (mounted) setState(() => _error = err.detail);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final t = context.t;
    final current = widget.settings.outputDevice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The selection is a record, because a null menu value would read as a dismissed menu.
        PopupMenuButton<({String? name})>(
          tooltip: '',
          position: PopupMenuPosition.under,
          onSelected: (choice) => unawaited(_select(choice.name)),
          itemBuilder: (context) => [
            for (final name in [null, ...widget.settings.outputDevices()])
              CheckedPopupMenuItem(
                value: (name: name),
                checked: name == current,
                child: Text(name ?? t.settings.outputSystemDefault, overflow: TextOverflow.ellipsis),
              ),
          ],
          child: _DropdownBox(
            leading: Icon(Icons.speaker_outlined, size: 16, color: palette.textMuted),
            text: current ?? t.settings.outputSystemDefault,
          ),
        ),
        const SizedBox(height: 6),
        Text(t.settings.outputHint, style: TextStyle(fontSize: 12, color: palette.textMuted)),
        if (_error case final error?) ...[
          const SizedBox(height: 6),
          Text(
            t.errors.outputDeviceFailed(error: error),
            style: TextStyle(fontSize: 12, color: palette.danger),
          ),
        ],
      ],
    );
  }
}

/// The interface language with its country's flag, and a menu of the shipped languages.
class _LanguagePicker extends StatelessWidget {
  const _LanguagePicker({required this.value, required this.onChanged});

  final Locale value;
  final ValueChanged<Locale> onChanged;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: PopupMenuButton<Locale>(
          tooltip: '',
          position: PopupMenuPosition.under,
          onSelected: onChanged,
          itemBuilder: (context) => [
            for (final locale in i18n.availableLocales())
              CheckedPopupMenuItem(
                value: locale,
                checked: locale == value,
                child: Row(
                  children: [
                    _Flag(locale),
                    const SizedBox(width: 10),
                    Flexible(child: Text(i18n.nativeName(locale), overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ),
          ],
          child: _DropdownBox(leading: _Flag(value), text: i18n.nativeName(value)),
        ),
      ),
    );
  }
}

/// The flag of [locale]'s country, or of its language's main country when the locale names none.
class _Flag extends StatelessWidget {
  const _Flag(this.locale);

  final Locale locale;

  static const ImageTheme _theme = ImageTheme(width: 20, height: 14, shape: RoundedRectangle(2));

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: switch (locale.countryCode) {
      final country? => CountryFlag.fromCountryCode(country, theme: _theme),
      null => CountryFlag.fromLanguageCode(locale.languageCode, theme: _theme),
    },
  );
}

/// The closed state of a settings menu: [leading], the chosen [text] and an arrow, in a bordered box.
class _DropdownBox extends StatelessWidget {
  const _DropdownBox({required this.leading, required this.text});

  final Widget leading;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.border),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: palette.text),
            ),
          ),
          Icon(Icons.expand_more, size: 16, color: palette.textMuted),
        ],
      ),
    );
  }
}

/// Whether sounds also play on the default device, with a hint on when that applies.
class _MonitorSwitch extends StatelessWidget {
  const _MonitorSwitch({required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Switch(
            value: settings.monitoring,
            onChanged: settings.setMonitoring,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        const SizedBox(height: 6),
        Text(t.settings.monitorHint, style: TextStyle(fontSize: 12, color: palette.textMuted)),
      ],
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
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SelectableText(widget.path, style: TextStyle(fontSize: 13, color: palette.text)),
        const SizedBox(height: 4),
        Text(t.settings.soundsFolderHint, style: TextStyle(fontSize: 12, color: palette.textMuted)),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => unawaited(_open()),
          icon: const Icon(Icons.folder_open_outlined, size: 16),
          label: Text(t.settings.openFolder),
          style: OutlinedButton.styleFrom(
            foregroundColor: palette.text,
            side: BorderSide(color: palette.border),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
          ),
        ),
        if (_error case final error?) ...[
          const SizedBox(height: 6),
          Text(
            t.errors.openFolderFailed(error: error),
            style: TextStyle(fontSize: 12, color: palette.danger),
          ),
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
    final t = context.t;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SegmentedButton<ThemeMode>(
        segments: [
          ButtonSegment(
            value: ThemeMode.system,
            icon: const Icon(Icons.brightness_auto_outlined, size: 16),
            label: Text(t.settings.themeSystem),
          ),
          ButtonSegment(
            value: ThemeMode.light,
            icon: const Icon(Icons.light_mode_outlined, size: 16),
            label: Text(t.settings.themeLight),
          ),
          ButtonSegment(
            value: ThemeMode.dark,
            icon: const Icon(Icons.dark_mode_outlined, size: 16),
            label: Text(t.settings.themeDark),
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
