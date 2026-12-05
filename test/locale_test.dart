import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/app/locale.dart';

void main() {
  group('resolveAppLocale', () {
    test('regional languages map to Serbian Latin', () {
      for (final code in ['sr', 'cnr', 'bs', 'hr', 'sh']) {
        expect(resolveAppLocale([Locale(code)]), serbianLatin, reason: code);
      }
      expect(
        resolveAppLocale([
          const Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Cyrl'),
        ]),
        serbianLatin,
      );
    });

    test('English stays English', () {
      expect(resolveAppLocale([const Locale('en', 'GB')]), english);
    });

    test('first matching preference wins', () {
      expect(
        resolveAppLocale([const Locale('de'), const Locale('sr', 'ME')]),
        serbianLatin,
      );
      expect(
        resolveAppLocale([const Locale('en'), const Locale('sr')]),
        english,
      );
    });

    test('other languages and empty list fall back to English', () {
      expect(resolveAppLocale([const Locale('ru')]), english);
      expect(resolveAppLocale(const []), english);
      expect(resolveAppLocale(null), english);
    });
  });
}
