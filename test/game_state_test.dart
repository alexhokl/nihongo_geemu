import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_geemu/entry.dart';
import 'package:nihongo_geemu/game_state.dart';

import 'test_helpers.dart';

const _cat = Entry(
  kanji: '猫',
  kana: 'ねこ',
  english: ['cat', 'kitty'],
  labels: ['N5', 'nouns'],
  linkedKanji: '',
);

const _pretty = Entry(
  kanji: '',
  kana: 'きれい',
  english: ['pretty'],
  labels: ['N1', 'adjectives'],
  linkedKanji: '',
);

const _kanjiOnly = Entry(
  kanji: '漢',
  kana: '',
  english: ['han'],
  labels: ['N1', 'nouns'],
  linkedKanji: '',
);

const _open = Entry(
  kanji: '開く',
  kana: 'あく',
  english: ['to open (intransitive)'],
  labels: ['N4', 'verb pairs'],
  linkedKanji: '',
);

const _openTransitive = Entry(
  kanji: '開ける',
  kana: 'あける',
  english: ['to open (transitive)'],
  labels: ['N4', 'transitive'],
  linkedKanji: '開く',
);

GameState _single(Entry entry, {Entry? subEntry, bool studyMode = false}) {
  return GameState(
    questions: [questionOf(entry, subEntry: subEntry)],
    level: 'N5',
    label: 'nouns',
    studyMode: studyMode,
  );
}

void main() {
  group('GameState constructor', () {
    test('marks the first question as shown', () {
      final state = _single(_cat);

      expect(state.questionIndex, 0);
      expect(state.questions.single.shown, isTrue);
      expect(state.shownCount(), 1);
      expect(state.totalQuestionCount(), 1);
    });

    test('throws when there are no questions', () {
      expect(
        () => GameState(questions: [], level: 'N5', label: 'nouns'),
        throwsException,
      );
    });

    test('throws in study mode when there are no questions', () {
      expect(
        () => GameState(
          questions: [],
          level: 'N5',
          label: 'nouns',
          studyMode: true,
        ),
        throwsException,
      );
    });
  });

  group('quiz mode', () {
    test('next picks unshown questions until all are answered', () {
      final state = GameState(
        questions: [questionOf(_cat), questionOf(_pretty), questionOf(_open)],
        level: 'N5',
        label: 'nouns',
      );
      final seen = {state.questionIndex};

      state.answeredCorreclty();
      expect(state.next(), isTrue);
      seen.add(state.questionIndex);
      state.skip();
      expect(state.next(), isTrue);
      seen.add(state.questionIndex);
      state.answeredCorreclty();

      expect(seen, {0, 1, 2});
      expect(state.completedAllQuestions(), isTrue);
      expect(state.next(), isFalse);
      expect(state.questionIndex, -1);
      expect(state.correctCount(), 2);
      expect(state.incorrectCount(), 1);
      expect(state.incorrectAnsweredQuestions(), hasLength(1));
    });

    test('skip records an incorrect answer', () {
      final state = _single(_cat)..skip();

      expect(state.questions.single.answered, isTrue);
      expect(state.questions.single.correct, isFalse);
      expect(state.incorrectAnsweredQuestions().single.kanji, '猫');
    });
  });

  group('study mode', () {
    test('visits every question once, then completes', () {
      final state = GameState(
        questions: [questionOf(_cat), questionOf(_pretty)],
        level: 'N5',
        label: 'nouns',
        studyMode: true,
      );
      final first = state.questionIndex;

      expect(state.studyCompleted(), isFalse);
      expect(state.next(), isTrue);
      expect(state.questionIndex, isNot(first));
      expect(state.shownCount(), 2);
      expect(state.next(), isFalse);
      expect(state.studyCompleted(), isTrue);
    });
  });

  group('answers', () {
    test('accepts kana or kanji and trims input', () {
      final state = _single(_cat);

      state.updateUserAnswer('  ねこ ');
      expect(state.questions.single.userInput, 'ねこ');
      expect(state.isCorrectAnswer(), isTrue);

      state.updateUserAnswer('猫');
      expect(state.isCorrectAnswer(), isTrue);

      state.updateUserAnswer('いぬ');
      expect(state.isCorrectAnswer(), isFalse);
    });

    test('filled needs the main answer', () {
      final state = _single(_cat);

      expect(state.filled(), isFalse);
      state.updateUserAnswer('x');
      expect(state.filled(), isTrue);
    });

    test('verb pairs need both answers to be filled and correct', () {
      final state = _single(_open, subEntry: _openTransitive);

      state.updateUserAnswer('あく');
      expect(state.filled(), isFalse);
      expect(state.isCorrectAnswer(), isFalse);

      state.updateSubUserAnswer(' 開ける ');
      expect(state.subUserInput, '開ける');
      expect(state.filled(), isTrue);
      expect(state.isCorrectAnswer(), isTrue);

      state.updateSubUserAnswer('あける');
      expect(state.isCorrectAnswer(), isTrue);

      state.updateSubUserAnswer('しめる');
      expect(state.isCorrectAnswer(), isFalse);
    });
  });

  group('display helpers', () {
    test('show kanji with kana for a single entry', () {
      final state = _single(_cat);

      expect(state.currentSubEntry(), isNull);
      expect(state.subEntryEnglish(), isNull);
      expect(state.answerForDisplay(), '猫 (ねこ)');
      expect(state.answerForSubEntryDisplay(), '');
      expect(state.jishoWordMain(), '猫');
      expect(state.jishoWordSub(), '');
      expect(state.firstEnglish(), 'cat');
    });

    test('fall back to kana when there is no kanji', () {
      final state = _single(_pretty);

      expect(state.answerFOrMainEntryDisplay(), 'きれい');
      expect(state.jishoWordMain(), 'きれい');
    });

    test('use kanji alone when there is no kana', () {
      expect(_single(_kanjiOnly).answerFOrMainEntryDisplay(), '漢');
    });

    test('join both verbs of a verb pair', () {
      final state = _single(_open, subEntry: _openTransitive);

      expect(state.currentSubEntry()?.kanji, '開ける');
      expect(state.subEntryEnglish(), 'to open (transitive)');
      expect(state.answerForDisplay(), '開く (あく) / 開ける (あける)');
      expect(state.jishoWordSub(), '開ける');
    });

    test('sub entry display falls back to kanji or kana alone', () {
      expect(
        _single(_open, subEntry: _kanjiOnly).answerForSubEntryDisplay(),
        '漢',
      );
      final kanaOnly = _single(_open, subEntry: _pretty);
      expect(kanaOnly.answerForSubEntryDisplay(), 'きれい');
      expect(kanaOnly.jishoWordSub(), 'きれい');
    });
  });
}
