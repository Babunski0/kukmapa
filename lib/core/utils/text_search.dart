/// Lower-cases and strips Serbian diacritics so "djecje" finds "Dječje".
String normalizeForSearch(String text) {
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    buffer.write(_folding[char] ?? char);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

const _folding = {
  'č': 'c',
  'ć': 'c',
  'š': 's',
  'ž': 'z',
  'đ': 'dj',
  'é': 'e',
  'è': 'e',
  'ä': 'a',
  'ö': 'o',
  'ü': 'u',
};

/// True when every word of [query] occurs in one of [candidates].
bool matchesSearch(String query, Iterable<String> candidates) {
  final words = normalizeForSearch(query).split(' ').where((w) => w.isNotEmpty);
  if (words.isEmpty) return true;
  final haystack = candidates.map(normalizeForSearch).join(' | ');
  return words.every(haystack.contains);
}
