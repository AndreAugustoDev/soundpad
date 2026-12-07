import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soundpad/data/services/preferences.dart';
import 'package:soundpad/ui/core/localization/i18n.dart';

/// Messages of a slang file by dotted key (`topBar.searchHint`), without `@` comment entries.
Map<String, String> _messages(File file) {
  final messages = <String, String>{};
  void walk(Map<String, Object?> node, String prefix) {
    for (final MapEntry(:key, :value) in node.entries) {
      if (key.startsWith('@')) continue;
      switch (value) {
        case final Map<String, Object?> group:
          walk(group, '$prefix$key.');
        case final String message:
          messages['$prefix$key'] = message;
        default:
          fail('${file.path}: $prefix$key is neither a text nor a group');
      }
    }
  }

  walk(jsonDecode(file.readAsStringSync()) as Map<String, Object?>, '');
  return messages;
}

/// Parameters of a message with their types, e.g. `{name}` or `{maxMb: int}`.
Set<String> _placeholders(String message) =>
    RegExp(r'\{(\w+(?::\s*\w+)?)\}').allMatches(message).map((m) => m.group(1)!.replaceAll(' ', '')).toSet();

void main() {
  test('lists every locale with the fallback first', () {
    final locales = availableLocales();
    expect(locales.map((l) => l.toLanguageTag()), ['en-US', 'pt-BR']);
    expect(nativeName(locales[1]), 'Português (Brasil)');
  });

  test('matches by tag, then by language', () {
    final locales = availableLocales();
    expect(bestMatch(locales, const Locale('pt', 'BR')), const Locale('pt', 'BR'));
    expect(bestMatch(locales, const Locale('pt')), const Locale('pt', 'BR'));
    expect(bestMatch(locales, const Locale('en', 'GB')), const Locale('en', 'US'));
    expect(bestMatch(locales, const Locale('de', 'DE')), isNull);
    expect(detect(locales, const [Locale('de'), Locale('pt', 'PT')]), const Locale('pt', 'BR'));
    expect(detect(locales, const [Locale('de')]), fallbackLocale);
  });

  test('restores only shipped locales', () {
    final locales = availableLocales();
    expect(parseLocale(locales, 'pt-BR'), const Locale('pt', 'BR'));
    expect(parseLocale(locales, 'pt'), isNull);
    expect(parseLocale(locales, 'xx'), isNull);
    expect(parseLocale(locales, null), isNull);
  });

  test('fills message variables in every language', () {
    for (final locale in supportedLocales) {
      expect(translationsOf(locale).delete.body(fileName: 'horn.mp3'), contains('"horn.mp3"'));
    }
  });

  test('texts follow the closest shipped locale', () {
    expect(translationsOf(const Locale('pt')).settings.title, 'Configurações');
    expect(translationsOf(const Locale('de')).settings.title, 'Settings');
  });

  test('every locale has the same messages and variables as the reference', () {
    final reference = _messages(File('locales/en-US.i18n.json'));
    final files = Directory('locales').listSync().whereType<File>().where((f) => f.path.endsWith('.i18n.json'));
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
