/// Text in several languages, read from JSON as either `{"sr": .., "en": ..}`
/// or a plain string that is the same in every language.
class LocalizedText {
  const LocalizedText(this.values) : _all = null;

  const LocalizedText.all(String text) : values = const {}, _all = text;

  factory LocalizedText.fromJson(Object? json) => switch (json) {
    final String text => LocalizedText.all(text),
    final Map<String, dynamic> map => LocalizedText({
      for (final MapEntry(:key, :value) in map.entries) key: value.toString(),
    }),
    _ => throw FormatException('Expected a string or {lang: text}: $json'),
  };

  final Map<String, String> values;
  final String? _all;

  static const placeholderMarker = 'TODO(data)';
  static const _fallbackLanguages = ['en', 'sr'];

  /// Every translation (used for search, so either language matches).
  Iterable<String> get all => _all != null ? [_all] : values.values;

  /// Text for [languageCode], falling back to English, Serbian, then any.
  String resolve(String languageCode) {
    if (_all != null) return _all;
    return values[languageCode] ??
        _fallbackLanguages.map((l) => values[l]).nonNulls.firstOrNull ??
        values.values.firstOrNull ??
        '';
  }
}

/// What to show for an optional data field.
sealed class FieldText {
  const FieldText();

  /// Classifies [text] in [languageCode]: missing/empty, placeholder, or real.
  static FieldText of(LocalizedText? text, String languageCode) {
    final value = text?.resolve(languageCode).trim() ?? '';
    if (value.isEmpty) return const FieldMissing();
    if (value.startsWith(LocalizedText.placeholderMarker)) {
      return const FieldPending();
    }
    return FieldValue(value);
  }
}

/// No value: the field is hidden.
class FieldMissing extends FieldText {
  const FieldMissing();
}

/// `TODO(data)`: shown as "information coming soon".
class FieldPending extends FieldText {
  const FieldPending();
}

class FieldValue extends FieldText {
  const FieldValue(this.text);
  final String text;
}
