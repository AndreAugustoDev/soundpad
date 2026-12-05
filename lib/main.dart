/// Application bootstrap: logging, the media backend, saved preferences and the sounds folder.
library;

import 'dart:developer' as developer;
import 'dart:io';

import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path/path.dart' as p;

import 'src/app.dart';
import 'src/audio.dart';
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
  MediaKit.ensureInitialized();
  final preferences = await Preferences.load();

  // `sounds/` is resolved against the working directory once; absolute paths keep image and audio paths valid.
  final soundsDir = Directory(p.normalize(p.absolute('sounds')));

  runApp(SoundpadApp(preferences: preferences, soundsDir: soundsDir, audio: AudioEngine()));
}
