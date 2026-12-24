import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hsum_chaint/core/theme/app_theme.dart';
import 'package:hsum_chaint/data/models/mobile_models.dart';
import 'package:hsum_chaint/data/models/user_model.dart';
import 'package:hsum_chaint/data/repositories/mobile_repository.dart';
import 'package:hsum_chaint/features/mobile/calendar_screen.dart';
import 'package:hsum_chaint/features/mobile/common.dart';
import 'package:hsum_chaint/features/mobile/full_calendar_screen.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'widget_test.dart';

Map<String, dynamic> _donationJson(
  int id, {
  int status = DonationStatus.scheduled,
  String donorName = 'ဦးမောင်မောင်',
  int type = 0,
  String customType = '',
}) => {
  'id': id,
  'donorId': 7,
  'donorName': donorName,
  'monasterySpaceId': 4,
  'donationType': type,
  'customDonationTypeName': customType,
  'status': status,
  'amount': 10000,
};

CalendarSummary _summaryWithDays(List<Map<String, dynamic>> days) =>
    CalendarSummary(
      days.fold<int>(
        0,
        (sum, d) => sum + ((d['donationsCount'] as num?)?.toInt() ?? 0),
      ),
      0,
      days,
    );

void main() {
  setUpAll(() => initializeDateFormatting('my'));

  final monk = UserModel.fromJson({
    ...session,
    'role': 'Monk',
    'userType': 'Monk',
    'permissions': const [
      'Donation.Review',
      'Donation.Create',
      'Donation.View',
    ],
  });
  const mine = [
    Monastery(
      id: 4,
      name: 'မဟာစည်ကျောင်း',
      spacePermissions: {
        'Donation.Review',
        'Donation.Schedule',
        'Donation.Cancel',
      },
    ),
  ];

  testWidgets(
    'phone calendar card opens FullCalendarScreen from empty space and link, but not from month arrows or month picker',
    (tester) async {
      // Arrange
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final adapter = FakeAdapter(
        (_) => ok({'totalDonationsCount': 0, 'totalAmount': 0, 'days': []}),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CalendarScreen(
              repo: MobileRepository(service(adapter)),
              user: monk,
              mine: mine,
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Act & Assert: tapping bottom link opens FullCalendarScreen
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ပြက္ခဒိန်အပြည့်ကြည့်ရန် ›'));
      await tester.pumpAndSettle();
      expect(find.byType(FullCalendarScreen), findsOneWidget);

      await tester.tap(find.byTooltip('နောက်သို့'));
      await tester.pumpAndSettle();
      expect(find.byType(FullCalendarScreen), findsNothing);

      // Act & Assert: tapping empty card space (e.g. weekday header "Sun") opens FullCalendarScreen
      await tester.ensureVisible(find.text('Sun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sun'));
      await tester.pumpAndSettle();
      expect(find.byType(FullCalendarScreen), findsOneWidget);

      await tester.tap(find.byTooltip('နောက်သို့'));
      await tester.pumpAndSettle();
      expect(find.byType(FullCalendarScreen), findsNothing);

      // Act & Assert: tapping next-month arrow stays on CalendarScreen
      await tester.ensureVisible(find.byTooltip('နောက်လ'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('နောက်လ'));
      await tester.pumpAndSettle();
      expect(find.byType(FullCalendarScreen), findsNothing);

      // Act & Assert: tapping month name opens picker sheet, not FullCalendarScreen
      final nextMonth = DateTime(DateTime.now().year, DateTime.now().month + 1);
      final monthLabel =
          '${burmeseMonths[nextMonth.month - 1]} ${toBurmeseDigits('${nextMonth.year}')}';
      await tester.ensureVisible(find.text(monthLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(monthLabel));
      await tester.pumpAndSettle();
      expect(find.text('လနှင့် နှစ် ရွေးချယ်ရန်'), findsOneWidget);
      expect(find.byType(FullCalendarScreen), findsNothing);
    },
  );

  testWidgets(
    'wide-screen calendar card day tap filters agenda without opening FullCalendarScreen',
    (tester) async {
      // Arrange
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final adapter = FakeAdapter(
        (_) => ok({'totalDonationsCount': 0, 'totalAmount': 0, 'days': []}),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CalendarScreen(
              repo: MobileRepository(service(adapter)),
              user: monk,
              mine: mine,
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      final now = DateTime.now();
      final day15 = find.bySemanticsLabel(
        RegExp(
          '^${RegExp.escape(burmeseDayMonth(DateTime(now.year, now.month, 15)))}',
        ),
      );
      await tester.tap(day15);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(FullCalendarScreen), findsNothing);
    },
  );

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets(
      'FullCalendarScreen styles past, today, future, and selected circles in ${brightness.name} mode',
      (tester) async {
        // Arrange
        final theme = brightness == Brightness.light
            ? AppTheme.lightTheme
            : AppTheme.darkTheme;
        final scheme = theme.colorScheme;
        final now = DateTime.now();
        final currentMonth = DateTime(now.year, now.month);
        final pastDay = now.day > 1 ? 1 : null;
        final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
        final futureDay = now.day < daysInMonth ? daysInMonth : null;
        final initialDay = futureDay ?? now.day;

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: FullCalendarScreen(
              repo: MobileRepository(service(FakeAdapter((_) => ok(null)))),
              user: monk,
              mine: mine,
              initialMonth: currentMonth,
              initialDay: initialDay,
              initialSummary: _summaryWithDays(const []),
            ),
          ),
        );
        await tester.pumpAndSettle();

        BoxDecoration circleDecorationFor(int day) {
          final cell = find.bySemanticsLabel(
            RegExp(
              '^${RegExp.escape(burmeseDayMonth(DateTime(now.year, now.month, day)))}',
            ),
          );
          final containers = tester.widgetList<Container>(
            find.descendant(of: cell, matching: find.byType(Container)),
          );
          return containers
              .map((c) => c.decoration)
              .whereType<BoxDecoration>()
              .firstWhere((d) => d.shape == BoxShape.circle && d.color != null);
        }

        // Assert today fill
        expect(circleDecorationFor(now.day).color, scheme.primary);

        // Assert past fill if current month has a past day
        if (pastDay != null) {
          final expectedPastFill = brightness == Brightness.dark
              ? scheme.surfaceContainerHighest
              : scheme.onSurface;
          expect(circleDecorationFor(pastDay).color, expectedPastFill);
        }

        // Assert future outline and selected outer ring
        if (futureDay != null) {
          final cell = find.bySemanticsLabel(
            RegExp(
              '^${RegExp.escape(burmeseDayMonth(DateTime(now.year, now.month, futureDay)))}',
            ),
          );
          final circleDecorations = tester
              .widgetList<Container>(
                find.descendant(of: cell, matching: find.byType(Container)),
              )
              .map((c) => c.decoration)
              .whereType<BoxDecoration>()
              .where((d) => d.shape == BoxShape.circle)
              .toList();
          expect(circleDecorations.length, greaterThanOrEqualTo(2));
          expect(
            circleDecorations.any((d) => d.border?.top.color == scheme.primary),
            isTrue,
          );
          expect(
            circleDecorations.any(
              (d) =>
                  d.color == Colors.transparent &&
                  d.border?.top.color == scheme.outline,
            ),
            isTrue,
          );
        }
      },
    );
  }

  testWidgets(
    'selecting a day updates header and breakdown without API calls, truncates >3 donations, and opens DayDonationsScreen',
    (tester) async {
      // Arrange
      final adapter = FakeAdapter((_) => ok(null));
      final month = DateTime(2026, 12);
      final summary = _summaryWithDays([
        {
          'day': 5,
          'donationsCount': 5,
          'donations': [
            _donationJson(1, status: DonationStatus.pendingReview),
            _donationJson(2, status: DonationStatus.accepted),
            _donationJson(3, status: DonationStatus.scheduled),
            _donationJson(4, status: DonationStatus.completed),
            _donationJson(5, status: DonationStatus.scheduled),
          ],
        },
      ]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: FullCalendarScreen(
            repo: MobileRepository(service(adapter)),
            user: monk,
            mine: mine,
            initialMonth: month,
            initialDay: 1,
            initialSummary: summary,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Empty day 1 state
      expect(find.text('ဤရက်အတွင်း လှူဒါန်းမှု မရှိသေးပါ'), findsOneWidget);
      expect(find.text('ဤနေ့၏ အလှူစာရင်း ကြည့်ရန်'), findsOneWidget);

      // Act: tap day 5
      final day5 = find.bySemanticsLabel(
        RegExp('^${RegExp.escape(burmeseDayMonth(DateTime(2026, 12, 5)))}'),
      );
      await tester.tap(day5);
      await tester.pumpAndSettle();

      // Assert: no network call made, header & counts updated, 5 donations -> 3 + "နောက်ထပ် ၂ ခု"
      expect(adapter.requests, isEmpty);
      expect(find.text('၅'), findsWidgets);
      expect(find.text('၅ ခု'), findsOneWidget);
      expect(find.text('နောက်ထပ် ၂ ခု'), findsOneWidget);

      // Act: open DayDonationsScreen
      await tester.ensureVisible(find.text('ဤနေ့၏ အလှူစာရင်း ကြည့်ရန်'));
      await tester.tap(find.text('ဤနေ့၏ အလှူစာရင်း ကြည့်ရန်'));
      await tester.pumpAndSettle();
      expect(find.byType(DayDonationsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'month change hides stale dots while loading, carries filters, and supports error retry',
    (tester) async {
      // Arrange
      final pendingNextMonth = Completer<Map<String, dynamic>>();
      var failSecondCall = true;
      final adapter = FakeAdapter((req) {
        if (req.queryParameters['month'] == 1) {
          if (failSecondCall) {
            failSecondCall = false;
            return pendingNextMonth.future.then((body) => ok(body));
          }
          return ok({'totalDonationsCount': 0, 'totalAmount': 0, 'days': []});
        }
        return ok({'totalDonationsCount': 0, 'totalAmount': 0, 'days': []});
      });

      final initialSummary = _summaryWithDays([
        {
          'day': 6,
          'donationsCount': 1,
          'donations': [_donationJson(10)],
        },
      ]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: FullCalendarScreen(
            repo: MobileRepository(service(adapter)),
            user: monk,
            mine: mine,
            initialMonth: DateTime(2026, 12),
            initialDay: 6,
            initialSummary: initialSummary,
            monasteryId: 4,
            status: DonationStatus.scheduled,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('၁ ခု'), findsWidgets);

      // Act: tap next month
      await tester.tap(find.byTooltip('နောက်လ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));

      // Assert: loading bar shown, old day details hidden, filters carried
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('ဤနေ့၏ အလှူစာရင်း ကြည့်ရန်'), findsNothing);
      final req = adapter.requests.last;
      expect(req.queryParameters['year'], 2027);
      expect(req.queryParameters['month'], 1);
      expect(req.queryParameters['monasterySpaceId'], 4);
      expect(req.queryParameters['status'], DonationStatus.scheduled);

      // Act: complete with error -> retry
      pendingNextMonth.completeError(Exception('network'));
      await tester.pumpAndSettle();
      expect(find.text('ပြန်လည် ကြိုးစားမည်'), findsOneWidget);

      await tester.tap(find.text('ပြန်လည် ကြိုးစားမည်'));
      await tester.pumpAndSettle();
      expect(find.text('ဤနေ့၏ အလှူစာရင်း ကြည့်ရန်'), findsOneWidget);
    },
  );

  testWidgets(
    'FullCalendarScreen reloads and returns true when DayDonationsScreen reports a change',
    (tester) async {
      // Arrange
      var calendarFetches = 0;
      final adapter = FakeAdapter((req) {
        if (req.path.endsWith('/calendar')) {
          calendarFetches++;
          return ok({'totalDonationsCount': 0, 'totalAmount': 0, 'days': []});
        }
        if (req.path.endsWith('/review')) {
          return ok({'id': 50, 'status': DonationStatus.accepted});
        }
        return ok(null);
      });

      final initialSummary = _summaryWithDays([
        {
          'day': 5,
          'donationsCount': 1,
          'donations': [
            _donationJson(50, status: DonationStatus.pendingReview),
          ],
        },
      ]);

      bool? poppedResult;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  poppedResult = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => FullCalendarScreen(
                        repo: MobileRepository(service(adapter)),
                        user: monk,
                        mine: mine,
                        initialMonth: DateTime(2026, 12),
                        initialDay: 5,
                        initialSummary: initialSummary,
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Act: open DayDonationsScreen, approve donation, pop back
      await tester.ensureVisible(find.text('ဤနေ့၏ အလှူစာရင်း ကြည့်ရန်'));
      await tester.tap(find.text('ဤနေ့၏ အလှူစာရင်း ကြည့်ရန်'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('လက်ခံမည်'));
      await tester.tap(find.text('လက်ခံမည်'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('လက်ခံမည်'),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: FullCalendarScreen refetched and returns true on pop
      expect(calendarFetches, 1);
      await tester.tap(find.byTooltip('နောက်သို့'));
      await tester.pumpAndSettle();
      expect(poppedResult, isTrue);
    },
  );

  testWidgets(
    'FullCalendarScreen renders cleanly at 320px and 375px with 1.0x and 2.0x text scale',
    (tester) async {
      for (final size in const [Size(320, 640), Size(375, 812)]) {
        for (final scale in const [1.0, 2.0]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: FullCalendarScreen(
                key: ValueKey('${size.width}-$scale'),
                repo: MobileRepository(service(FakeAdapter((_) => ok(null)))),
                user: monk,
                mine: mine,
                initialMonth: DateTime(2026, 12),
                initialDay: 5,
                initialSummary: _summaryWithDays([
                  {
                    'day': 5,
                    'donationsCount': 2,
                    'donations': [
                      _donationJson(1, status: DonationStatus.scheduled),
                      _donationJson(2, status: DonationStatus.completed),
                    ],
                  },
                ]),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  Future<void> pumpDecember(
    WidgetTester tester, {
    required int day,
    List<Map<String, dynamic>> donations = const [],
    List<Monastery> monasteries = mine,
    int? monasteryId,
    int? status,
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: FullCalendarScreen(
          key: UniqueKey(),
          repo: MobileRepository(service(FakeAdapter((_) => ok(null)))),
          user: monk,
          mine: monasteries,
          initialMonth: DateTime(2026, 12),
          initialDay: day,
          monasteryId: monasteryId,
          status: status,
          initialSummary: _summaryWithDays([
            {
              'day': day,
              'donationsCount': donations.length,
              'donations': donations,
            },
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('large date has room for tall and deep Burmese digits', (
    tester,
  ) async {
    // Arrange: Padauk digits span 0.887em above to 0.455em below the baseline
    const digitSpan = 0.887 + 0.455;

    // Act
    await pumpDecember(tester, day: 26);

    // Assert
    final number = find.byWidgetPredicate(
      (w) => w is Text && w.style?.fontSize == 96,
    );
    expect(tester.getSize(number).height, greaterThanOrEqualTo(96 * digitSpan));
    expect(
      tester.getTopLeft(find.text('ဒီဇင်ဘာ')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(number).dy),
    );
  });

  testWidgets('preview shows only scheduled times, in the app wording', (
    tester,
  ) async {
    // Arrange
    final pickup = DateTime(2026, 12, 6, 15).toUtc().toIso8601String();
    final dropoff = DateTime(2026, 12, 18, 10, 45);
    final created = DateTime(2026, 12, 6, 9, 20).toUtc().toIso8601String();

    // Act
    await pumpDecember(
      tester,
      day: 6,
      donations: [
        {..._donationJson(1), 'pickupTime': pickup, 'createdAt': created},
        {
          ..._donationJson(2),
          'dropoffTime': dropoff.toUtc().toIso8601String(),
          'createdAt': created,
        },
        {..._donationJson(3), 'createdAt': created},
      ],
    );

    // Assert
    expect(find.textContaining('· နေ့လယ် ၃:၀၀'), findsOneWidget);
    expect(
      find.textContaining('· ပြန်ပို့: ${dateLabel(dropoff)}'),
      findsOneWidget,
    );
    expect(find.textContaining('· အချိန် မသတ်မှတ်ရသေးပါ'), findsOneWidget);
    expect(find.textContaining('၉:၂၀'), findsNothing);
  });

  for (final (width, scale) in const [
    (390.0, 1.0),
    (320.0, 1.0),
    (320.0, 2.0),
  ]) {
    testWidgets('long monastery name fits the top bar at $width x$scale', (
      tester,
    ) async {
      // Arrange
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const name =
          'မဟာစည်သာသနာ့ရိပ်သာ ပရိယတ္တိစာသင်တိုက် ကျောင်းတိုက်ကြီး မန္တလေးမြို့';

      // Act
      await pumpDecember(
        tester,
        day: 24,
        monasteries: const [Monastery(id: 4, name: name)],
        monasteryId: 4,
        status: DonationStatus.scheduled,
        scale: scale,
      );

      // Assert
      expect(tester.takeException(), isNull);
      expect(tester.getTopRight(find.text(name)).dx, lessThanOrEqualTo(width));
    });
  }

  testWidgets('sabbath, plain and selected circles line up in a row', (
    tester,
  ) async {
    // Arrange: 24 December is a full moon day, 25 is selected, 22 is plain
    await pumpDecember(tester, day: 25);

    // Act
    double centerOf(String digits) =>
        tester.getCenter(find.text(digits).last).dy;

    // Assert
    expect(centerOf('၂၄'), moreOrLessEquals(centerOf('၂၂'), epsilon: 0.5));
    expect(centerOf('၂၅'), moreOrLessEquals(centerOf('၂၂'), epsilon: 0.5));
  });

  testWidgets('today sits before the month arrows on the right, no all label', (
    tester,
  ) async {
    // Arrange & Act
    await pumpDecember(tester, day: 5);

    // Assert
    final today = tester.getCenter(find.text('ယနေ့')).dx;
    final previous = tester.getCenter(find.byTooltip('ယခင်လ')).dx;
    final next = tester.getCenter(find.byTooltip('နောက်လ')).dx;
    final middle = tester.getCenter(find.byType(FullCalendarScreen)).dx;
    expect(today, greaterThan(middle));
    expect(previous, greaterThan(today));
    expect(next, greaterThan(previous));
    expect(find.text('အားလုံး'), findsNothing);
  });
}
