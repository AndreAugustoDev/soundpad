import 'dart:io';

import 'package:country_flags/country_flags.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soundpad/src/audio.dart';
import 'package:soundpad/src/i18n.dart';
import 'package:soundpad/src/preferences.dart';
import 'package:soundpad/src/settings.dart';
import 'package:soundpad/src/theme.dart';

void main() {
  group('SettingsController', () {
    test('starts from the system language and theme without saved preferences', () {
      final settings = SettingsController.load(Preferences.none(), const [Locale('pt', 'BR')], AudioEngine.disabled());
      expect(settings.locale, const Locale('pt', 'BR'));
      expect(settings.themeMode, ThemeMode.system);
    });

    test('notifies only on real changes', () {
      final settings = SettingsController(
        preferences: Preferences.none(),
        locale: const Locale('en', 'US'),
        themeMode: ThemeMode.system,
        audio: AudioEngine.disabled(),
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
      final settings = SettingsController(
        preferences: Preferences.none(),
        locale: const Locale('en', 'US'),
        themeMode: ThemeMode.system,
        audio: audio,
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
  });

  testWidgets('the page edits the theme and language and closes on Esc', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    final settings = SettingsController(
      preferences: Preferences.none(),
      locale: const Locale('en', 'US'),
      themeMode: ThemeMode.system,
      audio: AudioEngine.disabled(),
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
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsPage(settings: settings, soundsDir: folder),
                ),
              ),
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
    expect(Theme.of(tester.element(find.byType(SettingsPage))).brightness, Brightness.dark);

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
    expect(find.byType(SettingsPage), findsNothing);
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
        home: SettingsPage(
          settings: SettingsController(
            preferences: Preferences.none(),
            locale: const Locale('en', 'US'),
            themeMode: ThemeMode.dark,
            audio: AudioEngine.disabled(),
          ),
          soundsDir: folder,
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
        home: SettingsPage(
          settings: SettingsController(
            preferences: Preferences.none(),
            locale: const Locale('en', 'US'),
            themeMode: ThemeMode.light,
            audio: audio,
          ),
          soundsDir: Directory('sounds'),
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
}
