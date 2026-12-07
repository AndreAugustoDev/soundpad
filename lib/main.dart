/// Application bootstrap: logging, the audio output, saved preferences, the sounds folder and global shortcuts.
library;

import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

import 'data/repositories/playback/audio_engine.dart';
import 'data/services/folders.dart';
import 'data/services/hotkeys/system_hotkeys.dart';
import 'data/services/preferences.dart';
import 'ui/app.dart';
import 'ui/core/themes/theme.dart';
import 'utils/logging.dart';

final Logger _log = Logger('main');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _startLogging();

  final preferences = await Preferences.load();
  // Independent of each other: the folder and the shortcuts start while the audio output waits for its devices.
  final (audio, soundsDir, hotkeys, _) = await (
    AudioEngine.start(outputDevice: preferences.outputDevice, monitoring: preferences.monitoring),
    defaultSoundsDir(),
    SystemHotkeys.start(),
    _loadFonts(),
  ).wait;

  runApp(SoundpadApp(preferences: preferences, soundsDir: soundsDir, audio: audio, hotkeys: hotkeys));
}

/// Loads the bundled fonts; without them the text falls back to the system font, so a failure is only logged.
Future<void> _loadFonts() async {
  try {
    await loadFonts();
  } on Exception catch (error, stack) {
    _log.severe('Could not load the bundled fonts', error, stack);
  }
}

/// Sends every log record to `dart:developer` and to the log file, and logs the errors nothing else caught.
Future<void> _startLogging() async {
  Logger.root.level = Level.INFO;
  final directory = logDirectory(Platform.environment, Platform.operatingSystem);
  final file = directory == null ? null : await LogFile.open(directory);
  Logger.root.onRecord.listen((record) {
    developer.log(
      record.message,
      time: record.time,
      level: record.level.value,
      name: record.loggerName,
      error: record.error,
      stackTrace: record.stackTrace,
    );
    file?.write(record);
  });
  if (file != null) _log.info('Logging to ${file.path}');

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    _log.severe('Unhandled error in ${details.library ?? 'Flutter'}', details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    _log.severe('Unhandled error', error, stack);
    return true;
  };
}
