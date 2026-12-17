import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hsum_chaint/core/theme/app_theme.dart';
import 'package:hsum_chaint/core/utils/myanmar_date.dart';
import 'package:hsum_chaint/data/models/user_model.dart';
import 'package:hsum_chaint/data/repositories/mobile_repository.dart';
import 'package:hsum_chaint/features/mobile/calendar_screen.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'widget_test.dart' as fixtures;

void main() {
  setUpAll(() => initializeDateFormatting('my'));

  group('myanmarDateFromGregorian', () {
    test('matches exact known dates and leap-year second Waso', () {
      void expectDate(
        DateTime date,
        int year,
        String monthName,
        int moonPhase,
        int day, {
        bool? sabbath,
      }) {
        final mm = myanmarDateFromGregorian(date);
        expect(mm.year, year, reason: '$date year');
        expect(mm.monthName, monthName, reason: '$date monthName');
        expect(mm.moonPhase, moonPhase, reason: '$date moonPhase');
        expect(mm.day, day, reason: '$date day');
        if (sabbath != null) {
          expect(mm.isSabbath, sabbath, reason: '$date sabbath');
        }
      }

      expectDate(DateTime(2023, 8, 1), 1385, 'ဝါဆို', 1, 15);
      expectDate(DateTime(2026, 3, 2), 1387, 'တပေါင်း', 1, 15);
      expectDate(DateTime(2026, 4, 15), 1387, 'တန်ခူး', 3, 14);
      expectDate(DateTime(2026, 4, 16), 1387, 'ကဆုန်', 0, 1);
      expectDate(DateTime(2026, 4, 17), 1388, 'ကဆုန်', 0, 2);
      expectDate(DateTime(2026, 6, 29), 1388, 'ပထမဝါဆို', 1, 15);
      expectDate(DateTime(2026, 7, 29), 1388, 'ဝါဆို', 1, 15);
      expectDate(DateTime(2026, 12, 4), 1388, 'တန်ဆောင်မုန်း', 2, 10);
      expectDate(DateTime(2026, 12, 9), 1388, 'တန်ဆောင်မုန်း', 3, 15);
      expectDate(DateTime(2026, 12, 17), 1388, 'နတ်တော်', 0, 8, sabbath: true);
      expectDate(DateTime(2026, 12, 24), 1388, 'နတ်တော်', 1, 15);
      expectDate(DateTime(2027, 5, 20), 1389, 'ကဆုန်', 1, 15);
      expectDate(DateTime(2027, 7, 18), 1389, 'ဝါဆို', 1, 15);
      expectDate(DateTime(2027, 11, 13), 1389, 'တန်ဆောင်မုန်း', 1, 15);
    });

    test('formats fullLabel without comma in year', () {
      final mm = myanmarDateFromGregorian(DateTime(2026, 12, 17));
      expect(mm.fullLabel, '၁၃၈၈ ခုနှစ် နတ်တော်လဆန်း ၈ ရက်၊ ဥပုသ်နေ့');
      expect(
        myanmarMonthHeader(DateTime(2026, 12)),
        '၁၃၈၈ ခုနှစ်၊ တန်ဆောင်မုန်း – နတ်တော်',
      );
    });

    test('full moons from 2000 to 2100 are always 29 or 30 days apart', () {
      DateTime? prevFullMoon;
      var cursor = DateTime(2000, 1, 1);
      final end = DateTime(2100, 12, 31);
      while (!cursor.isAfter(end)) {
        final mm = myanmarDateFromGregorian(cursor);
        if (mm.moonPhase == 1) {
          if (prevFullMoon != null) {
            final gap = cursor.difference(prevFullMoon).inDays;
            expect(
              gap == 29 || gap == 30,
              isTrue,
              reason: 'gap $gap at $cursor',
            );
          }
          prevFullMoon = cursor;
        }
        cursor = cursor.add(const Duration(days: 1));
      }
      expect(prevFullMoon, isNotNull);
    });
  });

  testWidgets(
    'calendar shows Myanmar full moon for current month and no overflow at 320px 200% text',
    (tester) async {
      final adapter = fixtures.FakeAdapter((req) {
        if (req.path.contains('upcoming')) return fixtures.ok(null);
        return fixtures.ok({
          'totalDonationsCount': 0,
          'totalAmount': 0,
          'completedDonationsCount': 0,
          'days': const [],
        });
      });

      final now = DateTime.now();
      final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
      final hasFullMoonThisMonth = [
        for (var d = 1; d <= daysInMonth; d++)
          myanmarDateFromGregorian(DateTime(now.year, now.month, d)),
      ].any((mm) => mm.moonPhase == 1);

      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2.0)),
              child: child!,
            ),
            home: Scaffold(
              body: CalendarScreen(
                repo: MobileRepository(fixtures.service(adapter)),
                user: UserModel.fromJson(fixtures.session),
                mine: const [],
                onChanged: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      }

      if (hasFullMoonThisMonth) {
        expect(find.text('လပြည့်'), findsWidgets);
      }
    },
  );

  testWidgets(
    'day screen shows the whole Myanmar date on a phone beside the create button',
    (tester) async {
      // Arrange: the default test font is far wider than the app's Padauk
      final font = FontLoader('Padauk');
      for (final weight in ['Regular', 'Bold']) {
        font.addFont(rootBundle.load('assets/fonts/Padauk-$weight.ttf'));
      }
      await font.load();
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final user = UserModel.fromJson({
        ...fixtures.session,
        'roleId': 2,
        'permissions': ['Donation.Create'],
      });

      for (final scale in [1.0, 2.0]) {
        // Act
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: DayDonationsScreen(
              date: DateTime(2026, 12, 24),
              donations: const [],
              repo: MobileRepository(
                fixtures.service(fixtures.FakeAdapter((_) => fixtures.ok([]))),
              ),
              user: user,
              mine: const [],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Assert
        final label = find.text('၁၃၈၈ ခုနှစ် နတ်တော်လပြည့်နေ့၊ ဥပုသ်နေ့');
        expect(find.text('ဆွမ်းစာရင်းအသစ်'), findsOneWidget);
        expect(
          tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
          isFalse,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}
