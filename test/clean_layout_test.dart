import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hsum_chaint/data/providers/auth_provider.dart';
import 'package:hsum_chaint/data/repositories/auth_repository.dart';
import 'package:hsum_chaint/features/authentication/controllers/auth_controller.dart';
import 'package:hsum_chaint/features/home/screens/home_screen.dart';
import 'package:hsum_chaint/core/theme/app_theme.dart';
import 'package:hsum_chaint/core/theme/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hsum_chaint/data/models/mobile_models.dart';
import 'package:hsum_chaint/data/models/user_model.dart';
import 'package:hsum_chaint/data/repositories/mobile_repository.dart';
import 'package:hsum_chaint/features/mobile/calendar_screen.dart';
import 'package:hsum_chaint/features/mobile/common.dart';
import 'package:hsum_chaint/features/mobile/donations_screen.dart';
import 'package:hsum_chaint/features/mobile/full_calendar_screen.dart';
import 'widget_test.dart' as fixtures;

void main() {
  setUpAll(() => initializeDateFormatting('my'));
  testWidgets('calendar day selection and today do not refetch the month', (
    tester,
  ) async {
    final adapter = fixtures.FakeAdapter(
      (_) =>
          fixtures.ok({'totalDonationsCount': 0, 'totalAmount': 0, 'days': []}),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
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
    final month = DateTime.now();
    final dayFinder = find.bySemanticsLabel(
      RegExp(
        '^${RegExp.escape(burmeseDayMonth(DateTime(month.year, month.month, 15)))}',
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(dayFinder);
    await tester.pumpAndSettle();
    expect(find.byType(FullCalendarScreen), findsOneWidget);
    expect(
      adapter.requests.where((r) => r.path.endsWith('/calendar')),
      hasLength(1),
    );
    await tester.tap(find.byTooltip('နောက်သို့'));
    await tester.pumpAndSettle();
    expect(find.byType(FullCalendarScreen), findsNothing);
    await tester.ensureVisible(find.text('ယနေ့'));
    await tester.tap(find.text('ယနေ့'));
    await tester.pumpAndSettle();
    expect(find.byType(DayDonationsScreen), findsOneWidget);
    expect(
      adapter.requests.where((r) => r.path.endsWith('/calendar')),
      hasLength(1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'donations header block spans the full width so it starts at the 20px gutter',
    (tester) async {
      // Arrange
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final adapter = fixtures.FakeAdapter(
        (_) => fixtures.ok({
          'items': [],
          'nextCursor': null,
          'hasNextPage': false,
        }),
      );

      // Act
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DonationsScreen(
              repo: MobileRepository(fixtures.service(adapter)),
              user: UserModel.fromJson(fixtures.session),
              mine: const [],
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      final header = find.ancestor(
        of: find.byType(PageHeading),
        matching: find.byType(Padding),
      );
      expect(tester.getSize(header.first).width, 360);
      expect(tester.getTopLeft(find.byType(PageHeading)).dx, 20);
    },
  );

  testWidgets(
    'calendar filters apply once and cancelling leaves results unchanged',
    (tester) async {
      final adapter = fixtures.FakeAdapter(
        (_) => fixtures.ok({
          'totalDonationsCount': 0,
          'totalAmount': 0,
          'days': [],
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CalendarScreen(
              repo: MobileRepository(fixtures.service(adapter)),
              user: UserModel.fromJson(fixtures.session),
              mine: const [],
              statuses: [
                for (var i = 0; i < donationStatuses.length; i++)
                  DonationStatusItem(
                    id: i,
                    name: '$i',
                    label: donationStatuses[i],
                  ),
              ],
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('ကျောင်းတိုက်များ'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('ကျောင်းတိုက်များ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ကျောင်းတိုက်များ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('အားလုံး'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('ကပ်လှူပြီးစီး').last);
      await tester.tap(find.text('ကပ်လှူပြီးစီး').last);
      await tester.pumpAndSettle();
      Iterable<dynamic> calendarCalls() =>
          adapter.requests.where((r) => r.path.endsWith('/calendar'));
      expect(calendarCalls(), hasLength(1));
      await tester.tap(find.text('ရလဒ်များ ပြရန်'));
      await tester.pumpAndSettle();
      expect(calendarCalls(), hasLength(2));
      expect(calendarCalls().last.queryParameters['status'], 3);
      await tester.scrollUntilVisible(
        find.text('စစ်ထုတ်ထားသည်'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('စစ်ထုတ်ထားသည်'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('စစ်ထုတ်ထားသည်'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('စစ်ထုတ်မှုများ ရှင်းရန်'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('ပိတ်ရန်'));
      await tester.pumpAndSettle();
      expect(calendarCalls(), hasLength(2));
      expect(find.text('စစ်ထုတ်ထားသည်'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'shell adapts between desktop sidebar and mobile tabs with enlarged text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(Get.reset);
      Get.put(
        fixtures.service(
          fixtures.FakeAdapter((r) {
            if (r.path.endsWith('/calendar')) {
              return fixtures.ok({
                'totalDonationsCount': 0,
                'totalAmount': 0,
                'days': [],
              });
            }
            return fixtures.ok([], pagination: fixtures.pagination);
          }),
        ),
      );
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      Get.put<SharedPreferences>(prefs);
      Get.put(ThemeController());
      final auth = Get.put(AuthController(AuthRepository(AuthProvider())));
      auth.currentUser.value = UserModel.fromJson({
        ...fixtures.session,
        'name': 'အလှူရှင်',
      });
      for (final (size, scale, dark) in [
        (const Size(1440, 1000), 1.0, false),
        (const Size(390, 844), 1.0, true),
        (const Size(320, 900), 2.0, false),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: HomeScreen(key: ValueKey(size)),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(NotchedBottomNavItem),
          size.width >= 1000 ? findsNothing : findsNWidgets(4),
        );
        if (size.width >= 1000) expect(find.byType(ListTile), findsNWidgets(5));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('wide-screen calendar cards show backend status names', (
    tester,
  ) async {
    // Arrange
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final adapter = fixtures.FakeAdapter((req) {
      if (req.path.contains('upcoming')) return fixtures.ok(null);
      return fixtures.ok({
        'totalDonationsCount': 1,
        'totalAmount': 25000,
        'days': [
          {
            'day': 5,
            'donationsCount': 1,
            'donations': [
              {
                'id': 91,
                'donorId': 7,
                'monasterySpaceId': 4,
                'donationType': 0,
                'status': DonationStatus.completed,
                'amount': 25000,
              },
            ],
          },
        ],
      });
    });

    // Act
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: CalendarScreen(
            repo: MobileRepository(fixtures.service(adapter)),
            user: UserModel.fromJson(fixtures.session),
            mine: const [],
            statuses: const [
              DonationStatusItem(
                id: DonationStatus.completed,
                name: 'Completed',
                label: 'ပြီးမြောက်ပြီး',
              ),
            ],
            onChanged: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('ပြီးမြောက်ပြီး'), findsOneWidget);
  });
}
