import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/core/utils/text_search.dart';

void main() {
  test('normalizeForSearch folds case, diacritics and spaces', () {
    expect(normalizeForSearch('  Dječje   IGRALIŠTE '), 'djecje igraliste');
    expect(
      normalizeForSearch('Đurđevdan Žabljak Ćao'),
      'djurdjevdan zabljak cao',
    );
  });

  test('matchesSearch: every query word must appear', () {
    const names = ['Dječje igralište', "Children's playground"];
    expect(matchesSearch('', names), isTrue);
    expect(matchesSearch('djecje', names), isTrue);
    expect(matchesSearch('IGRAL', names), isTrue);
    expect(matchesSearch('play child', names), isTrue);
    expect(matchesSearch('play bazar', names), isFalse);
    expect(matchesSearch('bazar', names), isFalse);
  });
}
