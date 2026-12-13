import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_geemu/entry.dart';
import 'package:nihongo_geemu/game_state.dart';
import 'package:nihongo_geemu/study_page.dart';

import 'page_test_helpers.dart';
import 'test_helpers.dart';

GameState _study(List<Entry> entries, {Entry? subEntry}) => GameState(
  questions: [for (final e in entries) questionOf(e, subEntry: subEntry)],
  level: 'N5',
  label: 'nouns',
  studyMode: true,
);

void main() {
  late List<String> launched;

  setUp(() {
    launched = [];
    mockUrlLauncher(launched);
  });
  tearDown(clearChannelMocks);

  testWidgets('shows the word and its answer', (tester) async {
    await pumpGame(tester, _study([sampleEntries[0]]));

    expect(find.text('nouns at N5 [1/1]'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('cat'), findsOneWidget);
    expect(find.text('Answer'), findsOneWidget);
    expect(find.text('猫 (ねこ)'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      1.0,
    );

    await tester.tap(find.text('View on Jisho'));
    await tester.pump();
    expect(launched, ['https://jisho.org/word/${Uri.encodeComponent('猫')}']);
  });

  testWidgets('next goes through every card, then completes', (tester) async {
    final state = _study([sampleEntries[0], sampleEntries[1]]);
    await pumpGame(tester, state);
    expect(find.text('nouns at N5 [1/2]'), findsOneWidget);

    await tester.tap(find.byTooltip('next card'));
    await tester.pumpAndSettle();
    expect(find.text('nouns at N5 [2/2]'), findsOneWidget);

    await tester.tap(find.byTooltip('next card'));
    await tester.pumpAndSettle();
    expect(find.text('Study complete'), findsOneWidget);
    expect(find.text('You reviewed all 2 words!'), findsOneWidget);

    await tester.tap(find.byTooltip('home'));
    await tester.pumpAndSettle();
    expect(find.text('launcher'), findsOneWidget);
  });

  testWidgets('the home button leaves an unfinished study', (tester) async {
    await pumpGame(tester, _study([sampleEntries[0], sampleEntries[1]]));

    await tester.tap(find.byTooltip('home'));
    await tester.pumpAndSettle();

    expect(find.byType(StudyPage), findsNothing);
    expect(find.text('launcher'), findsOneWidget);
  });

  testWidgets('verb pairs show both verbs', (tester) async {
    await pumpGame(
      tester,
      _study([sampleEntries[3]], subEntry: sampleEntries[4]),
    );

    expect(find.text('intransitive'), findsOneWidget);
    expect(find.text('transitive'), findsOneWidget);
    expect(find.text('Intransitive verb'), findsOneWidget);
    expect(find.text('開く (あく)'), findsOneWidget);
    expect(find.text('Transitive verb'), findsOneWidget);
    expect(find.text('開ける (あける)'), findsOneWidget);

    await tester.tap(find.text('View intransitive on Jisho'));
    await tester.tap(find.text('View transitive on Jisho'));
    await tester.pump();
    expect(launched, hasLength(2));
  });
}
