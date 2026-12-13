import 'package:material_ui/material_ui.dart';
import 'package:flutter_helper/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_geemu/game_state.dart';
import 'package:nihongo_geemu/widgets/route.dart';

/// Opens the page for [state] on top of a launcher screen, so the home
/// button has somewhere to return to.
Future<void> pumpGame(WidgetTester tester, GameState state) async {
  await tester.pumpWidget(
    wrapForTest(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(createRoute(state)),
          child: const Text('launcher'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('launcher'));
  await tester.pumpAndSettle();
}

/// The text field labelled [label].
Finder field(String label) => find.widgetWithText(TextField, label);
