/// Interface languages: the shipped locales, their texts, their own names and operating system language matching.
///
/// Texts live in `locales/<language>-<COUNTRY>.i18n.json` and are compiled by slang (`task i18n`) into
/// [Translations], in `strings.g.dart`. Read them with `context.t`, e.g. `context.t.topBar.searchHint`: the
/// translations of the locale the `MaterialApp` shows, so widgets follow a language change like any other inherited
/// value.
library;

import 'package:material_ui/material_ui.dart';

import 'strings.g.dart';

export 'strings.g.dart' show AppLocale, Translations;

/// Flutter's [Locale] for a shipped [AppLocale].
Locale localeOf(AppLocale locale) => Locale.fromSubtags(
  languageCode: locale.languageCode,
  scriptCode: locale.scriptCode,
  countryCode: locale.countryCode,
);

/// Locale of the reference translation, used when no other matches.
final Locale fallbackLocale = localeOf(AppLocaleUtils.instance.baseLocale);

/// Every shipped locale, for `MaterialApp.supportedLocales`.
final List<Locale> supportedLocales = [for (final locale in AppLocale.values) localeOf(locale)];

/// Every shipped locale, the fallback first and the rest sorted by tag.
List<Locale> availableLocales() {
  final others = supportedLocales.where((l) => l != fallbackLocale).toList()
    ..sort((a, b) => a.toLanguageTag().compareTo(b.toLanguageTag()));
  return [fallbackLocale, ...others];
}

final Map<AppLocale, Translations> _built = {};

/// The texts of [locale], or of the closest shipped locale (same language, else the fallback).
Translations translationsOf(Locale locale) {
  final app = AppLocaleUtils.parseLocaleParts(
    languageCode: locale.languageCode,
    scriptCode: locale.scriptCode,
    countryCode: locale.countryCode,
  );
  return _built[app] ??= app.buildSync();
}

/// Access to the interface texts from a widget.
extension TranslationsContext on BuildContext {
  /// The texts of the locale this context shows; the widget rebuilds when it changes.
  Translations get t => translationsOf(Localizations.localeOf(this));
}

/// The language's own name, as shown in the language picker.
String nativeName(Locale locale) => translationsOf(locale).languageName;

/// The shipped locale matching [wanted] exactly, or else the first one with the same language code.
Locale? bestMatch(List<Locale> available, Locale wanted) {
  for (final locale in available) {
    if (locale.toLanguageTag() == wanted.toLanguageTag()) return locale;
  }
  for (final locale in available) {
    if (locale.languageCode == wanted.languageCode) return locale;
  }
  return null;
}

/// Picks the shipped locale for the first of the operating system's [preferred] languages that has a
/// translation, falling back to [fallbackLocale]. `pt-PT` finds `pt-BR` by matching the language code.
Locale detect(List<Locale> available, List<Locale> preferred) {
  for (final wanted in preferred) {
    final match = bestMatch(available, wanted);
    if (match != null) return match;
  }
  return fallbackLocale;
}

/// The shipped locale stored as [tag] by [Locale.toLanguageTag], or `null` if it is no longer shipped.
Locale? parseLocale(List<Locale> available, String? tag) {
  for (final locale in available) {
    if (locale.toLanguageTag() == tag) return locale;
  }
  return null;
}
