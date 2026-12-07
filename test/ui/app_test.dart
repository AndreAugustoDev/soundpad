import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:soundpad/data/repositories/playback/audio_engine.dart';
import 'package:soundpad/data/services/preferences.dart';
import 'package:soundpad/ui/app.dart';
import 'package:soundpad/ui/core/themes/theme.dart';
import 'package:soundpad/ui/home/widgets/category_row.dart';
import 'package:soundpad/ui/home/widgets/home_screen.dart';
import 'package:soundpad/ui/home/widgets/sound_pad.dart';
import 'package:soundpad/ui/settings/view_model/settings_view_model.dart';
import 'package:soundpad/ui/settings/widgets/settings_screen.dart';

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

    await tester.enterText(find.byType(TextField), 'intro');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SoundPad), findsOneWidget);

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

  testWidgets('opens the settings from the sidebar and the shortcut', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Settings (Ctrl+,)'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    // Esc closes the page without reaching the main window's handler.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsNothing);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.comma);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('plays from the library folder itself, listing it as General beside the folders', (tester) async {
    await touch(tester, ['bell.mp3', 'gong.wav']);
    await pumpApp(tester);
    // Loose files only: the pads fill the page and the sidebar lists no categories.
    expect(find.byType(SoundPad), findsNWidgets(2));
    expect(find.byType(CategoryRow), findsNothing);
    expect(find.text('Categories'), findsNothing);

    await touch(tester, ['memes/airhorn.mp3']);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
    await tester.pump();
    expect(find.widgetWithText(CategoryRow, 'General'), findsOneWidget);
    expect(find.widgetWithText(CategoryRow, 'memes'), findsOneWidget);
    expect(find.byType(SoundPad), findsNWidgets(2));
    await unmount(tester);
  });

  testWidgets('search ignores case and accents', (tester) async {
    await touch(tester, ['memes/Cabeça.mp3', 'memes/airhorn.mp3']);
    await pumpApp(tester);

    await tester.enterText(find.byType(TextField), 'CABECA');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SoundPad), findsOneWidget);
    expect(find.widgetWithText(SoundPad, 'Cabeça'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('stops reading the disk while the window is hidden', (tester) async {
    await pumpApp(tester);
    final binding = tester.binding;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);

    await touch(tester, ['bell.mp3']);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
    // No frames are drawn while hidden, so a sync that found the file would only have marked the page dirty.
    expect(tester.element(find.byType(HomeScreen)).dirty, isFalse);

    // Showing the window catches up at once.
    // Real I/O, so it runs outside the fake clock.
    await tester.runAsync(() async {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    expect(find.byType(SoundPad), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('explains an empty library', (tester) async {
    await pumpApp(tester);
    expect(find.text('No sounds yet'), findsOneWidget);
    expect(find.text(root.path), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('follows a switch to another library folder', (tester) async {
    await touch(tester, ['old/memes/airhorn.mp3', 'new/drums/kick.wav', 'new/drums/snare.wav']);
    final settings = SettingsViewModel(
      preferences: Preferences.none(),
      locale: const Locale('en', 'US'),
      themeMode: ThemeMode.dark,
      audio: audio,
      library: Directory(p.join(root.path, 'old')),
    );
    await tester.binding.setSurfaceSize(const Size(960, 640));
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark),
          home: HomeScreen(audio: audio, settings: settings),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.widgetWithText(CategoryRow, 'memes'), findsOneWidget);

    await tester.runAsync(() async {
      await settings.setLibrary(Directory(p.join(root.path, 'new')), move: false);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.widgetWithText(CategoryRow, 'memes'), findsNothing);
    expect(find.widgetWithText(CategoryRow, 'drums'), findsOneWidget);
    expect(find.byType(SoundPad), findsNWidgets(2));

    await unmount(tester);
  });
}
