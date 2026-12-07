/// Application root: applies the language and theme held by the settings.
library;

import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/repositories/playback/audio_engine.dart';
import '../data/services/hotkeys/system_hotkeys.dart';
import '../data/services/preferences.dart';
import 'core/localization/i18n.dart';
import 'core/themes/theme.dart';
import 'home/widgets/home_screen.dart';
import 'settings/view_model/settings_view_model.dart';

/// Root widget: applies the interface language and theme held by its [SettingsViewModel].
class SoundpadApp extends StatefulWidget {
  /// Creates the app reading its saved settings from [preferences]; the sounds come from the saved library folder,
  /// or [soundsDir] when none was chosen.
  const SoundpadApp({
    super.key,
    required this.preferences,
    required this.soundsDir,
    required this.audio,
    this.hotkeys = const NoHotkeys(),
  });

  /// Playback engine, owned and disposed by the caller.
  final AudioEngine audio;

  /// Registers the sounds' keyboard shortcuts with the system.
  final HotkeyRegistrar hotkeys;

  /// Saved settings.
  final Preferences preferences;

  /// Absolute path of the default sounds library.
  final Directory soundsDir;

  @override
  State<SoundpadApp> createState() => _SoundpadAppState();
}

class _SoundpadAppState extends State<SoundpadApp> {
  late final SettingsViewModel _settings = SettingsViewModel.load(
    widget.preferences,
    WidgetsBinding.instance.platformDispatcher.locales,
    widget.audio,
    widget.soundsDir,
  );

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _settings,
    builder: (context, _) => MaterialApp(
      title: 'Soundpad',
      debugShowCheckedModeBanner: false,
      locale: _settings.locale,
      supportedLocales: supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: _settings.themeMode,
      home: HomeScreen(audio: widget.audio, settings: _settings, hotkeys: widget.hotkeys),
    ),
  );
}
