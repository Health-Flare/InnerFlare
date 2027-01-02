// On-device check for part-logged periods (issue #160): seeds periods
// logged by first and last day only into the real encrypted database, then
// checks and captures what Insights and the calendar show.
//
// Simulators only: it deletes every log in the app it runs in. Run it with
// scripts/sim.sh check, which uses a simulator of its own.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inner_flare/core/providers/database_provider.dart';
import 'package:inner_flare/core/providers/now_provider.dart';
import 'package:inner_flare/core/security/biometric_gate.dart';
import 'package:inner_flare/core/theme/app_theme.dart';
import 'package:inner_flare/data/database/app_database.dart';
import 'package:inner_flare/features/calendar/screens/calendar_screen.dart';
import 'package:inner_flare/features/insights/screens/how_estimates_work_screen.dart';
import 'package:inner_flare/features/insights/screens/insights_screen.dart';
import 'package:integration_test/integration_test.dart';

import 'capture_helpers.dart';

const _noteTitle = 'Part-logged periods now count as one';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('part-logged periods count as one, and Insights says so', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        // Mid-month, so the whole fertile window is on one calendar page.
        nowProvider.overrideWithValue(() => fixedNow),
        appDatabaseProvider.overrideWith(
          (ref) => AppDatabase(
            biometricGate: const AlwaysAllowBiometricGate(),
          ).open(),
        ),
      ],
    );
    addTearDown(container.dispose);

    await seedPartLoggedPeriods(container);
    await binding.convertFlutterSurfaceToImage();

    await _show(tester, container, const InsightsScreen());
    expect(find.text('28 days'), findsOneWidget);
    expect(find.text(_noteTitle), findsOneWidget);
    await binding.takeScreenshot('1_insights_note');

    await tester.tap(find.text('How this works'));
    await tester.pumpAndSettle();
    expect(find.byType(HowEstimatesWorkScreen), findsOneWidget);
    await binding.takeScreenshot('2_how_estimates_work');

    // Now is Sep 25: last period Sep 11, estimated ovulation Sep 25.
    await _show(tester, container, const CalendarScreen());
    for (var day = 20; day <= 25; day++) {
      expect(
        find.byTooltip(
          RegExp('^9/$day: .*predicted fertile window', caseSensitive: false),
        ),
        findsOneWidget,
        reason: 'Sep $day',
      );
    }
    await binding.takeScreenshot('3_calendar_fertile_window');

    await _show(tester, container, const InsightsScreen(), textScale: 2);
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('4_insights_note_200_percent_text');

    await seedPartLoggedPeriods(container, periods: 1);
    await _show(tester, container, const InsightsScreen());
    expect(find.text('One cycle logged'), findsOneWidget);
    expect(find.text(_noteTitle), findsOneWidget);
    await binding.takeScreenshot('5_insights_one_period');

    // Fully logged periods: the same screen without the note.
    await seedDemoData(container);
    await _show(tester, container, const InsightsScreen());
    expect(find.text('Average cycle length'), findsOneWidget);
    expect(find.text(_noteTitle), findsNothing);
    await binding.takeScreenshot('6_insights_no_note');
  });
}

Future<void> _show(
  WidgetTester tester,
  ProviderContainer container,
  Widget screen, {
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      key: UniqueKey(),
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
