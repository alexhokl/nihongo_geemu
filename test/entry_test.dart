import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_geemu/entry.dart';
import 'package:nihongo_geemu/question.dart';

void main() {
  group('Entry', () {
    test('toString lists all fields', () {
      const entry = Entry(
        kanji: '猫',
        kana: 'ねこ',
        english: ['cat'],
        labels: ['N5'],
        linkedKanji: '',
      );

      expect(
        entry.toString(),
        'Entry{kanji: 猫, kana: ねこ, english: [cat], labels: [N5], '
        'linked_kanji: }',
      );
    });
  });

  group('Question', () {
    test('starts unanswered, unshown and without a sub entry', () {
      final question = Question(
        kanji: '猫',
        kana: 'ねこ',
        english: ['cat'],
        labels: ['N5'],
        linkedKanji: '',
      );

      expect(question.userInput, isEmpty);
      expect(question.correct, isFalse);
      expect(question.shown, isFalse);
      expect(question.answered, isFalse);
      expect(question.subEntry, isNull);
      expect(question.kanji, '猫');
    });
  });
}
