import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soundpad/l10n/app_localizations.dart';
import 'package:soundpad/src/i18n.dart';
import 'package:soundpad/src/preferences.dart';

/// Messages of an ARB file, without `@` metadata entries.
Map<String, String> _messages(File file) {
  final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  return {
    for (final entry in json.entries)
      if (!entry.key.startsWith('@')) entry.key: entry.value! as String,
  };
}

/// Placeholder names used by an ICU message, e.g. `{count}` or `{count, plural, ...}`.
Set<String> _placeholders(String message) => RegExp(r'\{(\w+)[,}]').allMatches(message).map((m) => m.group(1)!).toSet();

void main() {
  test('lists every locale with the fallback first', () {
    final locales = availableLocales();
    expect(locales.map((l) => l.toLanguageTag()), ['en', 'pt']);
    expect(nativeName(locales[1]), 'Português');
  });

  test('matches by tag, then by language', () {
    final locales = availableLocales();
    expect(bestMatch(locales, const Locale('pt', 'BR')), const Locale('pt'));
    expect(bestMatch(locales, const Locale('en', 'GB')), const Locale('en'));
    expect(bestMatch(locales, const Locale('de', 'DE')), isNull);
    expect(detect(locales, const [Locale('de'), Locale('pt', 'PT')]), const Locale('pt'));
    expect(detect(locales, const [Locale('de')]), fallbackLocale);
  });

  test('restores only shipped locales', () {
    final locales = availableLocales();
    expect(parseLocale(locales, 'pt'), const Locale('pt'));
    expect(parseLocale(locales, 'xx'), isNull);
    expect(parseLocale(locales, null), isNull);
  });

  test('fills message variables in every language', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      expect(l10n.deleteBody('horn.mp3'), contains('"horn.mp3"'));
      expect(l10n.gridSoundCount(1), startsWith('1 '));
      expect(l10n.gridSoundCount(3), startsWith('3 '));
    }
  });

  test('every locale has the same messages and variables as the reference', () {
    final reference = _messages(File('locales/app_en.arb'));
    final files = Directory('locales').listSync().whereType<File>().where((f) => f.path.endsWith('.arb'));
    for (final file in files) {
      final messages = _messages(file);
      expect(messages.keys.toSet(), reference.keys.toSet(), reason: file.path);
      for (final key in reference.keys) {
        expect(_placeholders(messages[key]!), _placeholders(reference[key]!), reason: '${file.path}: $key');
      }
    }
  });

  test('theme names round-trip', () {
    for (final mode in ThemeMode.values) {
      expect(parseThemeMode(themeModeName(mode)), mode);
    }
    expect(parseThemeMode('sepia'), isNull);
  });
}
