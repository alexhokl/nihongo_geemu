import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_geemu/data_operations.dart';

import 'test_helpers.dart';

void main() {
  group('getEntriesByLabel', () {
    test('keeps entries that have every selected label', () {
      final result = getEntriesByLabel(sampleEntries, ['N5', 'nouns']);

      expect(result.map((e) => e.kanji), ['猫', '犬']);
    });

    test('returns all entries when no label is selected', () {
      expect(getEntriesByLabel(sampleEntries, []), hasLength(6));
    });

    test('returns nothing when no entry matches', () {
      expect(getEntriesByLabel(sampleEntries, ['N1', 'nouns']), isEmpty);
    });
  });

  group('getQuestionsByVerbPairs', () {
    test('pairs each linked entry with its verb pair entry', () {
      final questions = getQuestionsByVerbPairs(
        sampleEntries,
        'N4',
        'verb pairs',
      );

      expect(questions, hasLength(1));
      expect(questions.single.kanji, '開く');
      expect(questions.single.english, ['to open (intransitive)']);
      expect(questions.single.subEntry?.kanji, '開ける');
    });

    test('skips linked entries whose pair is not in the selection', () {
      expect(
        getQuestionsByVerbPairs(sampleEntries, 'N5', 'verb pairs'),
        isEmpty,
      );
    });
  });

  group('setSelected', () {
    test('toggles the index and clears the others', () {
      final selected = [true, false, false];

      setSelected(selected, 2);
      expect(selected, [false, false, true]);

      setSelected(selected, 2);
      expect(selected, [false, false, false]);
    });
  });
}
