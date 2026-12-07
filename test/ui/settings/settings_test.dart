import 'dart:io';

import 'package:country_flags/country_flags.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:soundpad/data/repositories/library/relocate.dart';
import 'package:soundpad/data/repositories/playback/audio_engine.dart';
import 'package:soundpad/data/services/preferences.dart';
import 'package:soundpad/ui/core/localization/i18n.dart';
import 'package:soundpad/ui/core/themes/theme.dart';
import 'package:soundpad/ui/settings/view_model/settings_view_model.dart';
import 'package:soundpad/ui/settings/widgets/settings_screen.dart';

void main() {
  group('SettingsViewModel', () {
    test('starts from the system language and theme without saved preferences', () {
      final settings = SettingsViewModel.load(
        Preferences.none(),
        const [Locale('pt', 'BR')],
        AudioEngine.disabled(),
        Directory('sounds'),
      );
      expect(settings.locale, const Locale('pt', 'BR'));
      expect(settings.themeMode, ThemeMode.system);
    });

    test('notifies only on real changes', () {
      final settings = SettingsViewModel(
        preferences: Preferences.none(),
        locale: const Locale('en', 'US'),
        themeMode: ThemeMode.system,
        audio: AudioEngine.disabled(),
        library: Directory('sounds'),
      );
      var notified = 0;
      settings.addListener(() => notified++);

      settings.setThemeMode(ThemeMode.system);
      settings.setLocale(const Locale('en', 'US'));
      expect(notified, 0);

      settings.setThemeMode(ThemeMode.dark);
      settings.setLocale(const Locale('pt', 'BR'));
      expect(notified, 2);
      expect(settings.themeMode, ThemeMode.dark);
      expect(settings.locale, const Locale('pt', 'BR'));
    });

    test('monitoring is on by default and switches on the engine', () {
      expect(Preferences.none().monitoring, isTrue);
      final audio = AudioEngine.disabled();
      final settings = SettingsViewModel(
        preferences: Preferences.none(),
        locale: const Locale('en', 'US'),
        themeMode: ThemeMode.system,
        audio: audio,
        library: Directory('sounds'),
      );
      var notified = 0;
      settings.addListener(() => notified++);
      expect(settings.monitoring, isTrue);

      settings.setMonitoring(true);
      expect(notified, 0);
      settings.setMonitoring(false);
      expect(audio.monitoring, isFalse);
      expect(notified, 1);
    });

    test('switches the library, moving its contents when asked', () async {
      final root = await Directory.systemTemp.createTemp('soundpad_settings_test_');
      addTearDown(() => root.delete(recursive: true));
      final home = Directory(p.join(root.path, 'Soundpad'));
      await File(p.join(home.path, 'memes', 'horn.mp3')).create(recursive: true);
      final settings = SettingsViewModel(
        preferences: Preferences.none(),
        locale: const Locale('en', 'US'),
        themeMode: ThemeMode.system,
        audio: AudioEngine.disabled(),
        library: home,
      );
      var notified = 0;
      settings.addListener(() => notified++);
      expect(settings.isDefaultLibrary, isTrue);

      final kept = Directory(p.join(root.path, 'kept'));
      await settings.setLibrary(kept, move: false);
      expect(settings.library.path, kept.path);
      expect(settings.isDefaultLibrary, isFalse);
      expect(await File(p.join(home.path, 'memes', 'horn.mp3')).exists(), isTrue);

      await settings.setLibrary(home, move: false);
      final moved = Directory(p.join(root.path, 'moved'));
      await settings.setLibrary(moved, move: true);
      expect(await File(p.join(moved.path, 'memes', 'horn.mp3')).exists(), isTrue);
      expect(await Directory(p.join(home.path, 'memes')).exists(), isFalse);
      expect(notified, 3);

      // A failed move leaves the library as it was.
      await expectLater(
        settings.setLibrary(Directory(p.join(moved.path, 'inside')), move: true),
        throwsA(isA<RelocateException>()),
      );
      expect(settings.library.path, moved.path);
      expect(notified, 3);
    });
  });

  testWidgets('the page edits the theme and language and closes on Esc', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    final settings = SettingsViewModel(
      preferences: Preferences.none(),
      locale: const Locale('en', 'US'),
      themeMode: ThemeMode.system,
      audio: AudioEngine.disabled(),
      library: Directory('sounds'),
    );
    final folder = Directory('sounds');

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: settings,
        builder: (context, _) => MaterialApp(
          locale: settings.locale,
          supportedLocales: supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: settings.themeMode,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => SettingsScreen(settings: settings))),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.scrollUntilVisible(find.text(folder.path), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text(folder.path), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Dark'), -200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.dark);
    expect(Theme.of(tester.element(find.byType(SettingsScreen))).brightness, Brightness.dark);

    // The open page follows the language change at once.
    await tester.scrollUntilVisible(find.text('English (US)'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('English (US)'));
    await tester.pumpAndSettle();
    expect(find.byType(CountryFlag), findsNWidgets(3));
    // Tap the menu item itself: its text alone does not receive the tap.
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<Locale>, 'Português (Brasil)'));
    await tester.pumpAndSettle();
    expect(settings.locale, const Locale('pt', 'BR'));
    await tester.scrollUntilVisible(find.text('Configurações'), -200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Escuro'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('Open folder opens the library and shows why it failed', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    final folder = Directory('sounds');
    final opened = <String>[];
    var fail = false;
    Future<void> openFolder(String path) async {
      opened.add(path);
      if (fail) throw const ProcessException('explorer', [], 'not found');
    }

    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildTheme(Brightness.dark),
        home: SettingsScreen(
          settings: SettingsViewModel(
            preferences: Preferences.none(),
            locale: const Locale('en', 'US'),
            themeMode: ThemeMode.dark,
            audio: AudioEngine.disabled(),
            library: Directory('sounds'),
          ),
          openFolder: openFolder,
        ),
      ),
    );

    // Below the fold of a 640-pixel window.
    await tester.scrollUntilVisible(find.text('Open folder'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open folder'));
    await tester.pump();
    expect(opened, [folder.path]);
    expect(find.textContaining('Could not open'), findsNothing);

    fail = true;
    await tester.ensureVisible(find.text('Open folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open folder'));
    await tester.pump();
    expect(find.text('Could not open the folder: not found'), findsOneWidget);
  });

  testWidgets('the output picker offers the system default and shows why a switch failed', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    final audio = AudioEngine.disabled();
    expect(audio.outputDevices(), isEmpty);
    await expectLater(audio.setOutputDevice('CABLE Input'), throwsA(isA<AudioDeviceException>()));

    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildTheme(Brightness.light),
        home: SettingsScreen(
          settings: SettingsViewModel(
            preferences: Preferences.none(),
            locale: const Locale('en', 'US'),
            themeMode: ThemeMode.light,
            audio: audio,
            library: Directory('sounds'),
          ),
        ),
      ),
    );
    expect(find.text('System default'), findsOneWidget);

    await tester.tap(find.text('System default'));
    await tester.pumpAndSettle();
    // The open menu lists the default again, checked, above the (here empty) device list.
    expect(find.text('System default'), findsNWidgets(2));
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<({String? name})>, 'System default'));
    await tester.pumpAndSettle();
    expect(find.text('Could not switch the audio output: no audio output'), findsOneWidget);
  });

  testWidgets('Change folder asks whether the sounds move, then switches', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 900));
    final root = (await tester.runAsync(() => Directory.systemTemp.createTemp('soundpad_settings_page_')))!;
    addTearDown(() => root.delete(recursive: true));
    final home = Directory(p.join(root.path, 'Soundpad'));
    await tester.runAsync(() => File(p.join(home.path, 'bell.mp3')).create(recursive: true));
    final settings = SettingsViewModel(
      preferences: Preferences.none(),
      locale: const Locale('en', 'US'),
      themeMode: ThemeMode.dark,
      audio: AudioEngine.disabled(),
      library: home,
    );
    var picked = p.join(root.path, 'kept');
    Future<String?> pickFolder({String? initialDirectory, String? confirmButtonText}) async => picked;

    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildTheme(Brightness.dark),
        home: SettingsScreen(settings: settings, pickFolder: pickFolder),
      ),
    );

    /// Lets the real disk work started by a tap finish, then shows its result.
    Future<void> settle() async {
      for (var i = 0; i < 40 && (i < 8 || find.text('Moving the sounds…').evaluate().isNotEmpty); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
    }

    expect(find.text('Use the default folder'), findsNothing);
    await tester.tap(find.text('Change folder…'));
    await settle();
    expect(find.text('Move your sounds?'), findsOneWidget);
    await tester.tap(find.text('Only switch'));
    await settle();
    expect(settings.library.path, picked);
    expect(find.text(picked), findsOneWidget);
    expect(await tester.runAsync(() => File(p.join(home.path, 'bell.mp3')).exists()), isTrue);

    // The new folder is empty: going back to the default asks nothing.
    await tester.tap(find.text('Use the default folder'));
    await settle();
    expect(find.text('Move your sounds?'), findsNothing);
    expect(settings.library.path, home.path);

    picked = p.join(root.path, 'moved');
    await tester.tap(find.text('Change folder…'));
    await settle();
    expect(find.text('Move your sounds?'), findsOneWidget);
    await tester.tap(find.text('Move'));
    await settle();
    expect(settings.library.path, picked);
    expect(await tester.runAsync(() => File(p.join(picked, 'bell.mp3')).exists()), isTrue);

    // Moving into a folder inside the library is refused, and the reason shown.
    picked = p.join(picked, 'inside');
    await tester.runAsync(() => Directory(picked).create());
    await tester.tap(find.text('Change folder…'));
    await settle();
    await tester.tap(find.text('Move'));
    await settle();
    expect(find.textContaining('cannot be the sounds folder itself'), findsOneWidget);
    expect(settings.library.path, p.join(root.path, 'moved'));
  });
}
