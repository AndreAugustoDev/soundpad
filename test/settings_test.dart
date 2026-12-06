import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soundpad/l10n/app_localizations.dart';
import 'package:soundpad/src/preferences.dart';
import 'package:soundpad/src/settings.dart';
import 'package:soundpad/src/theme.dart';

void main() {
  group('SettingsController', () {
    test('starts from the system language and theme without saved preferences', () {
      final settings = SettingsController.load(Preferences.none(), const [Locale('pt', 'BR')]);
      expect(settings.locale, const Locale('pt'));
      expect(settings.themeMode, ThemeMode.system);
    });

    test('notifies only on real changes', () {
      final settings = SettingsController(
        preferences: Preferences.none(),
        locale: const Locale('en'),
        themeMode: ThemeMode.system,
      );
      var notified = 0;
      settings.addListener(() => notified++);

      settings.setThemeMode(ThemeMode.system);
      settings.setLocale(const Locale('en'));
      expect(notified, 0);

      settings.setThemeMode(ThemeMode.dark);
      settings.setLocale(const Locale('pt'));
      expect(notified, 2);
      expect(settings.themeMode, ThemeMode.dark);
      expect(settings.locale, const Locale('pt'));
    });
  });

  testWidgets('the page edits the theme and language and closes on Esc', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    final settings = SettingsController(
      preferences: Preferences.none(),
      locale: const Locale('en'),
      themeMode: ThemeMode.system,
    );
    final folder = Directory('sounds');

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: settings,
        builder: (context, _) => MaterialApp(
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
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
    expect(find.text(folder.path), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.dark);
    expect(Theme.of(tester.element(find.byType(SettingsPage))).brightness, Brightness.dark);

    // The open page follows the language change at once.
    await tester.tap(find.text('Português'));
    await tester.pumpAndSettle();
    expect(settings.locale, const Locale('pt'));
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
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: buildTheme(Brightness.dark),
        home: SettingsPage(
          settings: SettingsController(
            preferences: Preferences.none(),
            locale: const Locale('en'),
            themeMode: ThemeMode.dark,
          ),
          soundsDir: folder,
          openFolder: openFolder,
        ),
      ),
    );

    await tester.tap(find.text('Open folder'));
    await tester.pump();
    expect(opened, [folder.path]);
    expect(find.textContaining('Could not open'), findsNothing);

    fail = true;
    await tester.tap(find.text('Open folder'));
    await tester.pump();
    expect(find.text('Could not open the folder: not found'), findsOneWidget);
  });
}
