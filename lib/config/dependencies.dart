/// The services and repositories the app runs on, built once at startup and handed to the widgets.
library;

import 'dart:io';

import '../data/repositories/playback/audio_engine.dart';
import '../data/services/folders.dart';
import '../data/services/hotkeys/system_hotkeys.dart';
import '../data/services/preferences.dart';

/// What `SoundpadApp` needs: the saved [preferences], the [audio] output, the default [soundsDir] and the system
/// [hotkeys].
typedef Dependencies = ({Preferences preferences, AudioEngine audio, Directory soundsDir, HotkeyRegistrar hotkeys});

/// Loads the preferences, then starts the audio output on the saved device, resolves the default sounds folder and
/// starts the system shortcuts, the last three at once: the folder and the shortcuts start while the audio output
/// waits for its devices.
Future<Dependencies> loadDependencies() async {
  final preferences = await Preferences.load();
  final (audio, soundsDir, hotkeys) = await (
    AudioEngine.start(outputDevice: preferences.outputDevice, monitoring: preferences.monitoring),
    defaultSoundsDir(),
    SystemHotkeys.start(),
  ).wait;
  return (preferences: preferences, audio: audio, soundsDir: soundsDir, hotkeys: hotkeys);
}
