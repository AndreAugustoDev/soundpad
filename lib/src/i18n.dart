/// Interface languages: the shipped locales, their own names and operating system language matching.
///
/// Texts live in `locales/app_<lang>.arb` and are compiled by `flutter gen-l10n` into [AppLocalizations]; read
/// them with `AppLocalizations.of(context).messageId`. This library only chooses the language.
library;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Locale of the reference translation, used when no other matches.
const Locale fallbackLocale = Locale('en');

/// Every shipped locale, the fallback first and the rest sorted by tag.
List<Locale> availableLocales() {
  final others = AppLocalizations.supportedLocales.where((l) => l != fallbackLocale).toList()
    ..sort((a, b) => a.toLanguageTag().compareTo(b.toLanguageTag()));
  return [fallbackLocale, ...others];
}

/// The language's own name, as shown in the language picker.
String nativeName(Locale locale) => lookupAppLocalizations(locale).languageName;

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
/// translation, falling back to [fallbackLocale]. `pt-PT` finds `pt` by matching the language code.
Locale detect(List<Locale> available, List<Locale> preferred) {
  for (final wanted in preferred) {
    final match = bestMatch(available, wanted);
    if (match != null) return match;
  }
  return fallbackLocale;
}

/// The shipped locale stored as [tag] by [Locale.toLanguageTag], or `null` if it is no longer shipped.
Locale? parseLocale(List<Locale> available, String? tag) {
  if (tag == null) return null;
  for (final locale in available) {
    if (locale.toLanguageTag() == tag) return locale;
  }
  return null;
}
