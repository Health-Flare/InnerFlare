import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inner_flare/core/providers/cycle_day_log_repository_provider.dart';
import 'package:inner_flare/data/database/schema.dart';
import 'package:inner_flare/data/repositories/cycle_day_log_repository.dart';
import 'package:inner_flare/features/insights/screens/how_estimates_work_screen.dart';
import 'package:inner_flare/features/insights/screens/insights_screen.dart';
import 'package:sqflite_common/sqlite_api.dart';

import '../fixtures/cycle_day_log_fixtures.dart';
import '../helpers/test_app_builder.dart';
import '../helpers/test_database.dart';

void main() {
  setUpAll(useInMemoryTestDatabaseFactory);

  Database? openDb;
  tearDown(() async {
    await openDb?.close();
    openDb = null;
  });

  Future<CycleDayLogRepository> seededRepository(
    List<DateTime> periodStarts,
  ) async {
    final db = await openInMemoryTestDatabase(onCreate: onCreate);
    openDb = db;
    final repository = CycleDayLogRepository(db);
    for (final start in periodStarts) {
      await repository.save(periodStartLog(date: start));
    }
    return repository;
  }

  testWidgets('no history shows the honest empty state, no fabrication', (
    tester,
  ) async {
    final repository = await seededRepository(const []);
    await pumpTestApp(
      tester,
      const InsightsScreen(),
      overrides: [
        cycleDayLogRepositoryProvider.overrideWith((ref) async => repository),
      ],
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Not enough data yet'), findsOneWidget);
    expect(find.textContaining('days'), findsNothing);
  });

  testWidgets('exactly one period start explains a second cycle is needed', (
    tester,
  ) async {
    final repository = await seededRepository([DateTime.utc(2026, 8, 1)]);
    await pumpTestApp(
      tester,
      const InsightsScreen(),
      overrides: [
        cycleDayLogRepositoryProvider.overrideWith((ref) async => repository),
      ],
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('One cycle logged'), findsOneWidget);
    expect(find.textContaining('Average cycle length'), findsNothing);
  });

  testWidgets('two complete cycles show an average and a prediction, but no '
      'variability yet', (tester) async {
    final repository = await seededRepository(
      regularPeriodStarts(firstStart: DateTime.utc(2026, 7, 1), cycleCount: 3),
    );
    await pumpTestApp(
      tester,
      const InsightsScreen(),
      overrides: [
        cycleDayLogRepositoryProvider.overrideWith((ref) async => repository),
      ],
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Average cycle length'), findsOneWidget);
    expect(find.text('28 days'), findsOneWidget);
    expect(find.text('Predicted next period'), findsOneWidget);
    expect(find.text('Cycle variability'), findsNothing);
  });

  testWidgets(
    'three regular complete cycles add a variability figure with zero '
    'spread',
    (tester) async {
      final repository = await seededRepository(
        regularPeriodStarts(
          firstStart: DateTime.utc(2026, 5, 1),
          cycleCount: 4,
        ),
      );
      await pumpTestApp(
        tester,
        const InsightsScreen(),
        overrides: [
          cycleDayLogRepositoryProvider.overrideWith((ref) async => repository),
        ],
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Cycle variability'), findsOneWidget);
      expect(find.text('± 0 days'), findsOneWidget);
      expect(find.textContaining('varied by more than a week'), findsNothing);
    },
  );

  testWidgets(
    'with more than 6 cycles, the average says it uses the last 6, not all '
    'of them',
    (tester) async {
      final repository = await seededRepository(
        regularPeriodStarts(
          firstStart: DateTime.utc(2025, 12, 1),
          cycleCount: 10,
        ),
      );
      await pumpTestApp(
        tester,
        const InsightsScreen(),
        overrides: [
          cycleDayLogRepositoryProvider.overrideWith((ref) async => repository),
        ],
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Based on your last 6 cycles.'), findsOneWidget);
      expect(find.textContaining('last 9 cycles'), findsNothing);
    },
  );

  group('part-logged periods note (#160)', () {
    const title = 'Part-logged periods now count as one';

    /// [cycleCount] periods 28 days apart. The ones in [partLogged] have
    /// flow on day 1 and day 5 only, the rest on days 1 to 3.
    Future<void> pumpWith(
      WidgetTester tester, {
      required int cycleCount,
      required Set<int> partLogged,
    }) async {
      final repository = await seededRepository(const []);
      for (var cycle = 0; cycle < cycleCount; cycle++) {
        for (final offset in partLogged.contains(cycle) ? [0, 4] : [0, 1, 2]) {
          await repository.save(
            periodStartLog(
              date: DateTime.utc(2026, 1, 1 + cycle * 28 + offset),
            ),
          );
        }
      }
      await pumpTestApp(
        tester,
        const InsightsScreen(),
        overrides: [
          cycleDayLogRepositoryProvider.overrideWith((ref) async => repository),
        ],
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows above the statistics and opens the explanation', (
      tester,
    ) async {
      await pumpWith(tester, cycleCount: 3, partLogged: {1});

      expect(find.text('28 days'), findsOneWidget);
      expect(find.text(title), findsOneWidget);
      expect(
        find.textContaining('Earlier versions could count it as two'),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text(title)).dy,
        lessThan(tester.getTopLeft(find.text('Average cycle length')).dy),
      );

      await tester.tap(find.text('How this works'));
      await tester.pumpAndSettle();
      expect(find.byType(HowEstimatesWorkScreen), findsOneWidget);
    });

    testWidgets('shows with "One cycle logged"', (tester) async {
      await pumpWith(tester, cycleCount: 1, partLogged: {0});
      expect(find.text('One cycle logged'), findsOneWidget);
      expect(find.text(title), findsOneWidget);
    });

    testWidgets('"One cycle logged" with the note fits at 200% text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpWith(tester, cycleCount: 1, partLogged: {0});
      expect(tester.takeException(), isNull);
      expect(find.text(title), findsOneWidget);
    });

    testWidgets('is not shown when no period was part-logged', (tester) async {
      await pumpWith(tester, cycleCount: 3, partLogged: {});
      expect(find.text('Average cycle length'), findsOneWidget);
      expect(find.text(title), findsNothing);
    });

    testWidgets('goes away once the period is older than the average uses', (
      tester,
    ) async {
      // 6 cycles need the last 7 starts: periods 1 to 7 of 0 to 7.
      await pumpWith(tester, cycleCount: 8, partLogged: {0});
      expect(find.text('Based on your last 6 cycles.'), findsOneWidget);
      expect(find.text(title), findsNothing);
    });

    testWidgets('shows for the oldest period the average still uses', (
      tester,
    ) async {
      await pumpWith(tester, cycleCount: 8, partLogged: {1});
      expect(find.text(title), findsOneWidget);
    });
  });

  testWidgets('irregular cycles are called out rather than hidden', (
    tester,
  ) async {
    final db = await openInMemoryTestDatabase(onCreate: onCreate);
    openDb = db;
    final repository = CycleDayLogRepository(db);
    // Cycle lengths: 21, 35, 27 (a > 7 day spread within the window).
    for (final start in [
      DateTime.utc(2026, 1, 1),
      DateTime.utc(2026, 1, 22),
      DateTime.utc(2026, 2, 26),
      DateTime.utc(2026, 3, 25),
    ]) {
      await repository.save(periodStartLog(date: start));
    }

    await pumpTestApp(
      tester,
      const InsightsScreen(),
      overrides: [
        cycleDayLogRepositoryProvider.overrideWith((ref) async => repository),
      ],
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Average cycle length'), findsOneWidget);
    expect(find.textContaining('varied by more than a week'), findsOneWidget);
  });

  testWidgets('the app bar info button opens how estimates work, even '
      'with no history', (tester) async {
    final repository = await seededRepository(const []);
    await pumpTestApp(
      tester,
      const InsightsScreen(),
      overrides: [
        cycleDayLogRepositoryProvider.overrideWith((ref) async => repository),
      ],
    );
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byTooltip('How estimates work'));
    await tester.pumpAndSettle();

    expect(find.byType(HowEstimatesWorkScreen), findsOneWidget);
  });

  testWidgets('predictions link to how they are calculated, and the '
      'fertile window caveat states its assumption', (tester) async {
    final repository = await seededRepository(
      regularPeriodStarts(firstStart: DateTime.utc(2026, 7, 1), cycleCount: 3),
    );
    await pumpTestApp(
      tester,
      const InsightsScreen(),
      overrides: [
        cycleDayLogRepositoryProvider.overrideWith((ref) async => repository),
      ],
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.textContaining('about 14 days before your next period'),
      findsOneWidget,
    );
    expect(find.textContaining('not contraception'), findsOneWidget);

    final link = find.text('How is this calculated?');
    await tester.scrollUntilVisible(
      link,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.byType(HowEstimatesWorkScreen), findsOneWidget);
  });
}
