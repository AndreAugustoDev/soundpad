/// The settings shown and edited on the settings screen: language, theme, output device, monitoring and the
/// sounds folder, saved on every change.
library;

import 'dart:async';
import 'dart:io';

import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../data/repositories/library/relocate.dart';
import '../../../data/repositories/playback/audio_engine.dart';
import '../../../data/services/folders.dart' as folders;
import '../../../data/services/preferences.dart';
import '../../core/localization/i18n.dart' as i18n;
import '../widgets/settings_screen.dart';

final Logger _log = Logger('settings');

/// The interface language, theme, audio output device and sounds library folder, saved through [Preferences] as
/// soon as they change.
///
/// Shared by the app root, which applies them, and [SettingsScreen], which edits them, so the page stays current
/// while it is open. The output device is switched on [audio], which already plays through the saved one.
class SettingsViewModel extends ChangeNotifier {
  /// Creates the controller with [locale] and [themeMode] and the sounds in [library], saving later changes to
  /// [preferences]. The saved [outputDevice] is kept until another is chosen, even while it is not connected.
  /// [defaultLibrary], the folder used when none is chosen, is [library] unless given.
  SettingsViewModel({
    required this._preferences,
    required this._locale,
    required this._themeMode,
    required this._audio,
    required Directory library,
    Directory? defaultLibrary,
    String? outputDevice,
  }) : _library = library,
       defaultLibrary = defaultLibrary ?? library,
       _savedOutputDevice = outputDevice;

  /// Creates the controller from the values saved in [preferences]. Without them, the language is the first of
  /// the operating system's [systemLocales] that is shipped, the theme follows the system and the sounds are in
  /// [defaultLibrary].
  factory SettingsViewModel.load(
    Preferences preferences,
    List<Locale> systemLocales,
    AudioEngine audio,
    Directory defaultLibrary,
  ) {
    final available = i18n.availableLocales();
    final saved = preferences.library;
    return SettingsViewModel(
      preferences: preferences,
      locale: i18n.parseLocale(available, preferences.language) ?? i18n.detect(available, systemLocales),
      themeMode: preferences.themeMode ?? ThemeMode.system,
      audio: audio,
      library: saved != null && p.isAbsolute(saved) ? Directory(saved) : defaultLibrary,
      defaultLibrary: defaultLibrary,
      outputDevice: preferences.outputDevice,
    );
  }

  final Preferences _preferences;
  final AudioEngine _audio;
  Locale _locale;
  ThemeMode _themeMode;
  String? _savedOutputDevice;
  Directory _library;

  /// The library folder used when none was chosen: [folders.defaultSoundsDir].
  final Directory defaultLibrary;

  /// Absolute path of the sounds library.
  Directory get library => _library;

  /// Whether the library is the [defaultLibrary].
  bool get isDefaultLibrary => p.equals(_library.path, defaultLibrary.path);

  /// Switches the library to [folder] and saves the choice; with [move], everything in the current library is
  /// first moved into it (see [moveLibrary]). Playback stops either way, since the playing sound leaves the
  /// library shown.
  ///
  /// Throws a [RelocateException] when the move fails; the library is then left as it was.
  Future<void> setLibrary(Directory folder, {required bool move}) async {
    final target = Directory(p.normalize(folder.absolute.path));
    if (p.equals(target.path, _library.path)) return;
    await _audio.stop();
    if (move) await moveLibrary(_library, target);
    _log.info('Library switched from ${_library.path} to ${target.path}');
    _library = target;
    _changed();
  }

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
        library: isDefaultLibrary ? null : _library.path,
      ),
    );
  }
}
