import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nihongo_geemu/main.dart';
import 'package:nihongo_geemu/question_page.dart';
import 'package:nihongo_geemu/study_page.dart';

import 'test_helpers.dart';

/// Lets the database loading, which does real I/O, finish.
Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
}

Future<bool> _offline() async => false;
Future<bool> _online() async => true;

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('main');
    mockDocumentsDirectory(dir);
  });

  tearDown(() {
    clearChannelMocks();
    dir.deleteSync(recursive: true);
  });

  Future<void> pumpLoadedApp(WidgetTester tester) async {
    await tester.runAsync(() => createVocabDatabase(databasePathIn(dir)));
    await tester.pumpWidget(const NihongoGeemu(checkConnection: _offline));
    await pumpUntilFound(tester, find.text('JLPT Level'));
    // The offline warning covers the start button.
    ScaffoldMessenger.of(
      tester.element(find.text('JLPT Level')),
    ).removeCurrentSnackBar();
    await tester.pumpAndSettle();
  }

  testWidgets('offline without a database asks for a connection', (
    tester,
  ) async {
    await tester.pumpWidget(const NihongoGeemu(checkConnection: _offline));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    final message = find.text(
      'Please connect to the internet to download the question database.',
    );
    await pumpUntilFound(tester, message);

    expect(message, findsOneWidget);
    expect(find.text('日本語ゲーム'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('offline with a cached database uses it', (tester) async {
    await tester.runAsync(() => createVocabDatabase(databasePathIn(dir)));
    await tester.pumpWidget(const NihongoGeemu(checkConnection: _offline));
    await pumpUntilFound(tester, find.text('JLPT Level'));

    expect(
      find.text('No internet connection. Using cached question database.'),
      findsOneWidget,
    );
    for (final level in ['N5', 'N4', 'N1']) {
      expect(find.widgetWithText(ChoiceChip, level), findsOneWidget);
    }
    expect(find.text('nouns'), findsOneWidget);
    expect(find.text('Study mode (flashcards)'), findsOneWidget);
  });

  testWidgets('online downloads the database', (tester) async {
    final source = File('${dir.path}/source.db');
    await tester.runAsync(() => createVocabDatabase(source.path));
    final client = MockClient((request) async {
      if (request.url.path.startsWith('/storage/v1/')) {
        return http.Response('{}', 200);
      }
      return http.Response.bytes(await source.readAsBytes(), 200);
    });

    await tester.pumpWidget(
      NihongoGeemu(checkConnection: _online, httpClient: client),
    );
    await pumpUntilFound(tester, find.text('JLPT Level'));

    expect(find.widgetWithText(ChoiceChip, 'N5'), findsOneWidget);
    expect(File(databasePathIn(dir)).existsSync(), isTrue);
  });

  testWidgets('starts a quiz for the selected level and label', (tester) async {
    await pumpLoadedApp(tester);

    await tester.tap(find.byTooltip('start game'));
    await tester.pumpAndSettle();

    expect(find.byType(QuestionPage), findsOneWidget);
    expect(find.text('nouns at N5'), findsOneWidget);
  });

  testWidgets('starts a study session in study mode', (tester) async {
    await pumpLoadedApp(tester);

    await tester.tap(find.text('Study mode (flashcards)'));
    await tester.pump();
    await tester.tap(find.byTooltip('start game'));
    await tester.pumpAndSettle();

    expect(find.byType(StudyPage), findsOneWidget);
  });

  testWidgets('starts a verb pair quiz', (tester) async {
    await pumpLoadedApp(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'N4'));
    await tester.pump();
    await tester.tap(find.text('nouns'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('verb pairs').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('start game'));
    await tester.pumpAndSettle();

    expect(find.text('verb pairs at N4'), findsOneWidget);
    expect(find.text('to open (transitive)'), findsOneWidget);
  });

  testWidgets('warns when no questions match', (tester) async {
    await pumpLoadedApp(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'N1'));
    await tester.pump();
    await tester.tap(find.byTooltip('start game'));
    await tester.pump();

    expect(
      find.text('Sorry no questions found for the selected labels'),
      findsOneWidget,
    );
    expect(find.byType(QuestionPage), findsNothing);
  });
}
