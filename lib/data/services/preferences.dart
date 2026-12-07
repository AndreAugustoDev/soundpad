/// Saved preferences: the interface language, the theme, the audio output device, whether to monitor it and the
/// sounds library folder, nothing else.
library;

import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final Logger _log = Logger('preferences');

/// Storage key of the chosen interface language, as a locale tag such as `pt`.
const String languageKey = 'language';

/// Storage key of the chosen theme: `dark`, `light` or `system`.
const String themeKey = 'theme';

/// Storage key of the chosen output device's name; absent for the system default.
const String outputDeviceKey = 'outputDevice';

/// Storage key of whether sounds also play on the default device while another one is chosen; absent for on.
const String monitorKey = 'monitor';

/// Storage key of the sounds library folder's absolute path; absent for the default folder.
const String libraryFolderKey = 'library';

/// The stored name of a theme mode. See [parseThemeMode].
String themeModeName(ThemeMode mode) => switch (mode) {
  ThemeMode.dark => 'dark',
  ThemeMode.light => 'light',
  ThemeMode.system => 'system',
};

/// Reads a theme mode stored by [themeModeName]; `null` for an unknown value.
ThemeMode? parseThemeMode(String? name) => switch (name) {
  'dark' => ThemeMode.dark,
  'light' => ThemeMode.light,
  'system' => ThemeMode.system,
  _ => null,
};

/// Reads and writes the saved language, theme, output device, monitoring and library folder.
///
/// Works without storage too: when the platform store cannot be opened, nothing is remembered and a
/// warning is logged.
class Preferences {
  Preferences._(this._store);

  final SharedPreferencesWithCache? _store;

  /// Preferences that are never saved: every value reads as unset. For tests and previews.
  factory Preferences.none() => Preferences._(null);

  /// Opens the platform store.
  static Future<Preferences> load() async {
    try {
      final store = await SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(
          allowList: {languageKey, themeKey, outputDeviceKey, monitorKey, libraryFolderKey},
        ),
      );
      return Preferences._(store);
    } on Object catch (err, stack) {
      _log.warning('No persistent storage; language and theme will not be remembered', err, stack);
      return Preferences._(null);
    }
  }

  /// The saved locale tag, if any.
  String? get language => _store?.getString(languageKey);

  /// The saved theme mode, if any and still valid.
  ThemeMode? get themeMode => parseThemeMode(_store?.getString(themeKey));

  /// The saved output device's name, if one was chosen over the system default.
  String? get outputDevice => _store?.getString(outputDeviceKey);

  /// Whether sounds also play on the default device while another output device is chosen; on unless turned off.
  bool get monitoring => _store?.getBool(monitorKey) ?? true;

  /// The saved library folder, if one was chosen over the default.
  String? get library => _store?.getString(libraryFolderKey);

  /// Saves every preference; a `null` [outputDevice] stands for the system default, a `null` [library] for the
  /// default folder.
  Future<void> save({
    required Locale locale,
    required ThemeMode themeMode,
    required String? outputDevice,
    required bool monitoring,
    required String? library,
  }) async {
    final store = _store;
    if (store == null) return;
    try {
      await store.setString(languageKey, locale.toLanguageTag());
      await store.setString(themeKey, themeModeName(themeMode));
      if (outputDevice == null) {
        await store.remove(outputDeviceKey);
      } else {
        await store.setString(outputDeviceKey, outputDevice);
      }
      await store.setBool(monitorKey, monitoring);
      if (library == null) {
        await store.remove(libraryFolderKey);
      } else {
        await store.setString(libraryFolderKey, library);
      }
    } on Object catch (err, stack) {
      _log.warning('Failed to save preferences', err, stack);
    }
  }
}
