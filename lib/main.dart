/// Application bootstrap: logging, the audio output, saved preferences, the sounds folder and global shortcuts.
library;

import 'dart:developer' as developer;

import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

import 'src/app.dart';
import 'src/audio.dart';
import 'src/folders.dart';
import 'src/hotkeys.dart';
import 'src/preferences.dart';

Future<void> main() async {
  Logger.root.level = Level.INFO;
  Logger.root.onRecord.listen(
    (record) => developer.log(
      record.message,
      time: record.time,
      level: record.level.value,
      name: record.loggerName,
      error: record.error,
      stackTrace: record.stackTrace,
    ),
  );

  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await Preferences.load();
  final audio = await AudioEngine.start(outputDevice: preferences.outputDevice, monitoring: preferences.monitoring);

  final soundsDir = await defaultSoundsDir();
  final hotkeys = await SystemHotkeys.start();

  runApp(SoundpadApp(preferences: preferences, soundsDir: soundsDir, audio: audio, hotkeys: hotkeys));
}
