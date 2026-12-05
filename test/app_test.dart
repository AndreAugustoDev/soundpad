import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:soundpad/src/app.dart';
import 'package:soundpad/src/audio.dart';
import 'package:soundpad/src/pad.dart';
import 'package:soundpad/src/preferences.dart';

void main() {
  late Directory root;
  late AudioEngine audio;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('soundpad_app_test_');
    audio = AudioEngine.disabled();
  });
  tearDown(() async {
    audio.dispose();
    await root.delete(recursive: true);
  });

  /// Creates empty files at [relatives] under [root]; real I/O, so it runs outside the fake clock.
  Future<void> touch(WidgetTester tester, List<String> relatives) => tester.runAsync(() async {
    for (final relative in relatives) {
      final file = File(p.join(root.path, relative));
      await file.parent.create(recursive: true);
      await file.writeAsString('');
    }
  });

  /// Pumps the app on [root] and lets the first disk scan finish.
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    await tester.runAsync(() async {
      await tester.pumpWidget(SoundpadApp(preferences: Preferences.none(), soundsDir: root, audio: audio));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Unmounts the app so its sync timer stops.
  Future<void> unmount(WidgetTester tester) => tester.runAsync(() => tester.pumpWidget(const SizedBox()));

  testWidgets('shows categories, pads, search and Esc', (tester) async {
    await touch(tester, ['memes/airhorn.mp3', 'memes/sad trombone.ogg', 'music/intro.flac']);
    await pumpApp(tester);

    expect(find.widgetWithText(CategoryRow, 'memes'), findsOneWidget);
    expect(find.widgetWithText(CategoryRow, 'music'), findsOneWidget);
    expect(find.byType(SoundPad), findsNWidgets(2));
    expect(find.text('2 sounds'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'intro');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SoundPad), findsOneWidget);
    expect(find.text('Search results'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SoundPad), findsNWidgets(2));

    // Esc works with nothing focused too, as after a click on a pad.
    await tester.enterText(find.byType(TextField), 'air');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SoundPad), findsNWidgets(2));

    await tester.tap(find.widgetWithText(CategoryRow, 'music'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SoundPad), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('explains an empty library', (tester) async {
    await pumpApp(tester);
    expect(find.text('No categories yet'), findsOneWidget);
    expect(find.text(root.path), findsOneWidget);
    await unmount(tester);
  });
}
