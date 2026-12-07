import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:soundpad/data/repositories/playback/audio_engine.dart';
import 'package:soundpad/data/services/preferences.dart';
import 'package:soundpad/ui/home/view_model/home_view_model.dart';
import 'package:soundpad/ui/home/view_model/status_error.dart';
import 'package:soundpad/ui/settings/view_model/settings_view_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late AudioEngine audio;
  late SettingsViewModel settings;
  late HomeViewModel model;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('soundpad_home_test_');
    for (final relative in ['memes/airhorn.mp3', 'memes/Cabeça.mp3', 'music/intro.flac']) {
      final file = File(p.join(root.path, relative));
      await file.parent.create(recursive: true);
      await file.writeAsString('');
    }
    audio = AudioEngine.disabled();
    settings = SettingsViewModel(
      preferences: Preferences.none(),
      locale: const Locale('en', 'US'),
      themeMode: ThemeMode.dark,
      audio: audio,
      library: root,
    );
    model = HomeViewModel(audio: audio, settings: settings);
    await model.start();
  });

  tearDown(() async {
    model.dispose();
    settings.dispose();
    audio.dispose();
    await root.delete(recursive: true);
  });

  test('loads the categories and shows the selected one', () {
    expect([for (final category in model.categories) category.name], ['memes', 'music']);
    expect([for (final sound in model.visibleSounds()) sound.name], ['airhorn', 'Cabeça']);
    model.select(1);
    expect([for (final sound in model.visibleSounds()) sound.name], ['intro']);
  });

  test('searches every category, ignoring case and accents, and keeps the list while nothing changes', () {
    model.query = '  CABECA ';
    final found = model.visibleSounds();
    expect([for (final sound in found) sound.name], ['Cabeça']);
    expect(model.visibleSounds(), same(found));
  });

  test('a deleted sound leaves the library', () async {
    await model.delete(p.join(root.path, 'music', 'intro.flac'));
    expect(model.categories.last.sounds, isEmpty);
    expect(model.statusError, isNull);
  });

  test('a failed delete reaches the status bar until dismissed', () async {
    await model.delete(p.join(root.path, 'music', 'missing.flac'));
    expect(model.statusError, isA<DeleteError>());
    model.dismissError();
    expect(model.statusError, isNull);
  });
}
