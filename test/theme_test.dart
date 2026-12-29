import 'package:flutter_helper/testing.dart';
import 'package:flutter_helper/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nihongo_geemu/main.dart';

/// Chooses [label] on the open settings page and expects [mode] to be stored
/// and [brightness] to apply.
Future<void> _choose(
  WidgetTester tester,
  String label,
  ThemeMode mode,
  Brightness brightness,
) async {
  await tester.ensureVisible(find.text(label));
  await _settle(tester);
  await tester.tap(find.text(label));
  await _settle(tester);

  final context = tester.element(find.byType(ThemeModeField));
  expect(Theme.of(context).brightness, brightness);
  expect(await loadThemeMode(), mode);
}

/// Pumps past page and theme transitions. `pumpAndSettle` would wait forever
/// for the progress indicators of pages without a server.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('the settings page switches the theme', (tester) async {
    setUpInMemoryPrefs();
    // Without a database the home page keeps loading; the settings must be
    // reachable even then.
    await tester.pumpWidget(NihongoGeemu(checkConnection: () async => false));
    await _settle(tester);
    await tester.tap(find.byTooltip('settings'));
    await _settle(tester);

    await _choose(tester, 'Dark', ThemeMode.dark, Brightness.dark);
    await _choose(tester, 'Light', ThemeMode.light, Brightness.light);
  });
}
