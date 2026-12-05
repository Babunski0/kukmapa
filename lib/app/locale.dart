import 'dart:ui';

/// Serbian in Latin script. Plain `Locale('sr')` would make Flutter's built-in
/// Material strings Cyrillic.
const serbianLatin = Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn');
const english = Locale('en');

const supportedAppLocales = <Locale>[serbianLatin, english];

/// Languages whose speakers read Serbian Latin comfortably
/// (Serbian, Montenegrin, Bosnian, Croatian, Serbo-Croatian).
const _serbianLatinLanguages = {'sr', 'cnr', 'bs', 'hr', 'sh'};

/// Picks the app locale from the device's preferred locales: the first
/// regional language maps to Serbian Latin, English stays English, and any
/// other language falls back to English (most visitors are tourists).
Locale resolveAppLocale(List<Locale>? deviceLocales) {
  for (final locale in deviceLocales ?? const <Locale>[]) {
    if (_serbianLatinLanguages.contains(locale.languageCode)) {
      return serbianLatin;
    }
    if (locale.languageCode == english.languageCode) return english;
  }
  return english;
}
