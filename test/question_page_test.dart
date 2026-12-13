import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_geemu/game_state.dart';
import 'package:nihongo_geemu/question_page.dart';

import 'page_test_helpers.dart';
import 'test_helpers.dart';

GameState _quiz(List<int> entryIndexes) => GameState(
  questions: [for (final i in entryIndexes) questionOf(sampleEntries[i])],
  level: 'N5',
  label: 'nouns',
);

GameState _verbPair() => GameState(
  questions: [questionOf(sampleEntries[3], subEntry: sampleEntries[4])],
  level: 'N4',
  label: 'verb pairs',
);

FloatingActionButton _confirmButton(WidgetTester tester) =>
    tester.widget<FloatingActionButton>(
      find.widgetWithIcon(FloatingActionButton, Icons.play_arrow),
    );

void main() {
  late List<String> launched;

  setUp(() {
    launched = [];
    mockUrlLauncher(launched);
  });
  tearDown(clearChannelMocks);

  testWidgets('shows the English prompt and a disabled confirm button', (
    tester,
  ) async {
    await pumpGame(tester, _quiz([0]));

    expect(find.text('nouns at N5'), findsOneWidget);
    expect(find.text('cat'), findsOneWidget);
    expect(field('Kanji or Kana'), findsOneWidget);
    expect(_confirmButton(tester).onPressed, isNull);
  });

  testWidgets('a wrong answer asks to keep trying', (tester) async {
    final state = _quiz([0]);
    await pumpGame(tester, state);

    await tester.enterText(field('Kanji or Kana'), 'いぬ');
    await tester.pump();
    expect(_confirmButton(tester).onPressed, isNotNull);

    await tester.tap(find.byTooltip('confirm my answer'));
    await tester.pump();

    expect(find.text('Sorry keep trying!'), findsOneWidget);
    expect(state.questions.single.answered, isFalse);
  });

  testWidgets('a correct answer completes the game', (tester) async {
    final state = _quiz([0]);
    await pumpGame(tester, state);

    await tester.enterText(field('Kanji or Kana'), 'ねこ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Correct!'), findsOneWidget);
    expect(find.text('Congratulations!'), findsOneWidget);
    expect(find.text('You have completed all questions!'), findsOneWidget);
    expect(find.text('Incorrect answers (0)'), findsOneWidget);
    expect(find.text('You got it all correct!'), findsOneWidget);
  });

  testWidgets('skipping shows the answer, then the next question', (
    tester,
  ) async {
    final state = _quiz([0, 1]);
    await pumpGame(tester, state);
    final first = state.questions[state.questionIndex];

    await tester.tap(find.byTooltip("I don't know"));
    await tester.pumpAndSettle();

    expect(find.text('Actual answer'), findsOneWidget);
    expect(find.text('Answer: ${first.kanji} (${first.kana})'), findsOneWidget);
    await tester.tap(find.text('View on Jisho'));
    await tester.pump();
    expect(launched, hasLength(1));

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(first.answered, isTrue);
    expect(first.correct, isFalse);
    expect(find.text('Actual answer'), findsNothing);
    final second = state.questions[state.questionIndex];
    expect(second, isNot(same(first)));
    expect(find.text(second.english.first), findsOneWidget);
  });

  testWidgets('the results list the incorrect answers', (tester) async {
    await pumpGame(tester, _quiz([0]));

    await tester.tap(find.byTooltip("I don't know"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Congratulations!'), findsOneWidget);
    expect(find.text('Incorrect answers (1)'), findsOneWidget);
    expect(find.text('cat - 猫 (ねこ)'), findsOneWidget);

    await tester.tap(find.byTooltip('home'));
    await tester.pumpAndSettle();
    expect(find.text('launcher'), findsOneWidget);
  });

  testWidgets('the results separate several incorrect answers', (tester) async {
    await pumpGame(tester, _quiz([0, 1]));

    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip("I don't know"));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Incorrect answers (2)'), findsOneWidget);
    expect(find.text('cat - 猫 (ねこ)'), findsOneWidget);
    expect(find.text('dog - 犬 (いぬ)'), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('the home button leaves an unfinished game', (tester) async {
    await pumpGame(tester, _quiz([0]));

    await tester.tap(find.byTooltip('home'));
    await tester.pumpAndSettle();

    expect(find.byType(QuestionPage), findsNothing);
    expect(find.text('launcher'), findsOneWidget);
  });

  group('verb pairs', () {
    testWidgets('need both verbs to be answered', (tester) async {
      final state = _verbPair();
      await pumpGame(tester, state);

      expect(find.text('to open (intransitive)'), findsOneWidget);
      expect(find.text('to open (transitive)'), findsOneWidget);

      await tester.enterText(field('Kanji or Kana of intransitive verb'), 'あく');
      await tester.pump();
      expect(_confirmButton(tester).onPressed, isNull);

      await tester.enterText(field('Kanji or Kana of transitive verb'), 'あける');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Congratulations!'), findsOneWidget);
      expect(state.correctCount(), 1);
    });

    testWidgets('skipping shows both verbs and Jisho links', (tester) async {
      await pumpGame(tester, _verbPair());

      await tester.tap(find.byTooltip("I don't know"));
      await tester.pumpAndSettle();

      expect(find.text('intransitive: to open (intransitive)'), findsOneWidget);
      expect(find.text('transitive: to open (transitive)'), findsOneWidget);
      expect(find.text('Answer: 開く (あく) / 開ける (あける)'), findsOneWidget);

      await tester.tap(find.text('View intransitive on Jisho'));
      await tester.tap(find.text('View transitive on Jisho'));
      await tester.pump();
      expect(launched, [
        'https://jisho.org/word/${Uri.encodeComponent('開く')}',
        'https://jisho.org/word/${Uri.encodeComponent('開ける')}',
      ]);
    });
  });
}
