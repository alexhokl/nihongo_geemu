import 'package:material_ui/material_ui.dart';
import 'package:flutter_helper/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_geemu/game_state.dart';
import 'package:nihongo_geemu/question_page.dart';
import 'package:nihongo_geemu/study_page.dart';
import 'package:nihongo_geemu/widgets/button.dart';
import 'package:nihongo_geemu/widgets/jisho_link.dart';
import 'package:nihongo_geemu/widgets/route.dart';
import 'package:nihongo_geemu/widgets/score_bar.dart';
import 'package:nihongo_geemu/widgets/snack_bar.dart';

import 'test_helpers.dart';

GameState _state({bool studyMode = false}) => GameState(
  questions: [questionOf(sampleEntries[0]), questionOf(sampleEntries[1])],
  level: 'N5',
  label: 'nouns',
  studyMode: studyMode,
);

Finder _segments() => find.descendant(
  of: find.byType(ClipRRect),
  matching: find.byType(ColoredBox),
);

void main() {
  group('getButtonStack', () {
    testWidgets('stacks the buttons upwards from the bottom right', (
      tester,
    ) async {
      final stack = getButtonStack([
        FloatingActionButton(heroTag: 'a', onPressed: () {}),
        FloatingActionButton(heroTag: 'b', onPressed: () {}),
      ]);

      final positioned = stack.children.cast<Positioned>();
      expect(positioned.map((p) => p.bottom), [16.0, 80.0]);
      expect(positioned.map((p) => p.right), [16.0, 16.0]);

      await tester.pumpWidget(wrapForTest(stack));
      expect(find.byType(FloatingActionButton), findsNWidgets(2));
    });
  });

  group('createRoute', () {
    Future<void> pushRoute(WidgetTester tester, GameState state) async {
      await tester.pumpWidget(
        wrapForTest(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(createRoute(state)),
              child: const Text('go'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SlideTransition), findsWidgets);
      await tester.pumpAndSettle();
    }

    testWidgets('opens the question page in quiz mode', (tester) async {
      await pushRoute(tester, _state());
      expect(find.byType(QuestionPage), findsOneWidget);
    });

    testWidgets('opens the study page in study mode', (tester) async {
      await pushRoute(tester, _state(studyMode: true));
      expect(find.byType(StudyPage), findsOneWidget);
    });
  });

  group('snack bars', () {
    final cases = <String, void Function(BuildContext)>{
      'Please connect to the internet to download the question database.':
          noInternetConnectinoSnackBar,
      'No internet connection. Using cached question database.':
          workingOfflineSnackBar,
      'Sorry no questions found for the selected labels':
          noQuestionsFoundSnackBar,
      'Correct!': correctAnswerSnackBar,
      'Sorry keep trying!': wrongAnswerSnackBar,
    };

    for (final MapEntry(key: message, value: show) in cases.entries) {
      testWidgets('shows "$message"', (tester) async {
        await tester.pumpWidget(
          wrapForTest(
            Builder(
              builder: (context) => TextButton(
                onPressed: () => show(context),
                child: const Text('show'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('show'));
        await tester.pump();

        expect(find.text(message), findsOneWidget);
      });
    }
  });

  group('getScoreBar', () {
    Future<void> pumpScoreBar(WidgetTester tester, GameState state) {
      return tester.pumpWidget(
        wrapForTest(
          Builder(builder: (context) => getScoreBar(state, 20, context)),
        ),
      );
    }

    testWidgets('shows only the remaining segment at the start', (
      tester,
    ) async {
      final state = _state();
      await pumpScoreBar(tester, state);

      expect(find.text('correct'), findsOneWidget);
      expect(find.text('incorrect'), findsOneWidget);
      expect(find.text('total'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('0'), findsNWidgets(2));
      expect(_segments(), findsOneWidget);
    });

    testWidgets('shows correct and incorrect segments', (tester) async {
      final state = _state()..answeredCorreclty();
      state
        ..next()
        ..skip();
      await pumpScoreBar(tester, state);

      expect(find.text('1'), findsNWidgets(2));
      expect(_segments(), findsNWidgets(2));
    });
  });

  group('JishoLink', () {
    late List<String> launched;

    setUp(() {
      launched = [];
      mockUrlLauncher(launched);
    });
    tearDown(clearChannelMocks);

    testWidgets('opens the word on Jisho when tapped', (tester) async {
      await tester.pumpWidget(
        wrapForTest(const JishoLink(label: 'View on Jisho', word: '猫')),
      );

      await tester.tap(find.text('View on Jisho'));
      await tester.pump();

      expect(launched, ['https://jisho.org/word/%E7%8C%AB']);
    });

    testWidgets('ignores a failure to launch', (tester) async {
      mockUrlLauncherFailure();
      await tester.pumpWidget(
        wrapForTest(const JishoLink(label: 'View on Jisho', word: '猫')),
      );

      await tester.tap(find.text('View on Jisho'));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}
