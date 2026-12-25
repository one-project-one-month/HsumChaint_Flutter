import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart' hide fail;
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:hsum_chaint/core/theme/app_theme.dart';
import 'package:hsum_chaint/core/theme/theme_controller.dart';
import 'package:hsum_chaint/core/utils/myanmar_date.dart';
import 'package:hsum_chaint/data/models/mobile_models.dart';
import 'package:hsum_chaint/data/models/user_model.dart';
import 'package:hsum_chaint/data/providers/auth_provider.dart';
import 'package:hsum_chaint/data/repositories/auth_repository.dart';
import 'package:hsum_chaint/data/repositories/mobile_repository.dart';
import 'package:hsum_chaint/features/authentication/controllers/auth_controller.dart';
import 'package:hsum_chaint/features/home/screens/home_screen.dart';
import 'package:hsum_chaint/features/mobile/calendar_screen.dart';
import 'package:hsum_chaint/features/mobile/common.dart';
import 'package:hsum_chaint/features/mobile/donation_form.dart';
import 'package:hsum_chaint/features/mobile/donation_widgets.dart';
import 'package:hsum_chaint/features/mobile/full_calendar_screen.dart';
import 'package:hsum_chaint/features/mobile/monastery_detail_page.dart';
import 'package:hsum_chaint/features/mobile/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'widget_test.dart' show FakeAdapter, fail, ok, session, service;

final _monkUser = UserModel.fromJson({
  ...session,
  'roleId': 2,
  'name': 'U Monk',
  'permissions': [
    'Donation.Create',
    'Donation.Review',
    'Donation.Schedule',
    'Donation.Delete',
  ],
});

final _donorUser = UserModel.fromJson({
  ...session,
  'roleId': 3,
  'name': 'U Donor',
});

const _ownerMonastery = Monastery(
  id: 4,
  name: 'ကျောင်းတိုက်',
  roleId: 1,
  roleName: 'Owner',
  isOwner: true,
  spacePermissions: {
    'Space.ViewMembers',
    'Space.Update',
    'Space.InviteMember',
    'Space.UpdateMemberRole',
    'Space.RemoveMember',
    'Space.Delete',
    'Donation.Review',
    'Donation.Schedule',
    'Donation.Delete',
  },
);

const _viewerMonastery = Monastery(
  id: 4,
  name: 'ကျောင်းတိုက်',
  roleId: 4,
  roleName: 'Viewer',
  isOwner: false,
  spacePermissions: {'Space.ViewMembers'},
);

Widget _wrap(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.lightTheme,
  home: Scaffold(body: child),
);

/// Loads the app's real font, because the default test font has other widths.
Future<void> _loadPadauk() async {
  final font = FontLoader('Padauk');
  for (final weight in ['Regular', 'Bold']) {
    font.addFont(rootBundle.load('assets/fonts/Padauk-$weight.ttf'));
  }
  await font.load();
}

/// Expects every match to be painted whole, inside its nearest FittedBox.
void _expectNotClipped(WidgetTester tester, Finder labels) {
  expect(labels, findsWidgets);
  for (final element in labels.evaluate()) {
    final label = find.byElementPredicate((e) => e == element);
    final text = element.widget as Text;
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: label, matching: find.byType(RichText)),
    );
    expect(
      paragraph.size.width,
      greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity)),
      reason: '${text.data} is cut off',
    );
    final box = tester.getRect(
      find.ancestor(of: label, matching: find.byType(FittedBox)).first,
    );
    final painted = tester.getRect(label);
    expect(painted.left, greaterThanOrEqualTo(box.left - 0.01));
    expect(painted.right, lessThanOrEqualTo(box.right + 0.01));
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
  });
  tearDown(Get.reset);

  group('Step 1: account-specific status labels', () {
    test(
      'monk, donor, and donor-managing-monastery labels work on API success and failure',
      () async {
        // Arrange
        final apiAdapter = FakeAdapter(
          (r) => ok([
            {'id': 0, 'name': 'PendingReview', 'label': 'လျှောက်ထားဆဲ'},
            {'id': 1, 'name': 'Accepted', 'label': 'လက်ခံပြီး'},
            {'id': 2, 'name': 'Scheduled', 'label': 'အချိန်သတ်မှတ်ပြီး'},
            {'id': 3, 'name': 'Completed', 'label': 'ကပ်လှူပြီးစီး'},
            {'id': 4, 'name': 'Rejected', 'label': 'အလှူလက်မခံပါ'},
            {'id': 5, 'name': 'Cancelled', 'label': 'ရုပ်သိမ်းပြီး'},
          ]),
        );
        final failAdapter = FakeAdapter((r) => fail(500, 'network down'));

        // Act
        final apiItems = await MobileRepository(
          service(apiAdapter),
        ).fetchStatuses();
        final fallbackItems = await MobileRepository(
          service(failAdapter),
        ).fetchStatuses();

        // Assert
        for (final raw in [apiItems, fallbackItems]) {
          final monkLabels = applyAccountStatusLabels(
            raw,
            isMonk: _monkUser.isMonk,
          );
          final donorLabels = applyAccountStatusLabels(
            raw,
            isMonk: _donorUser.isMonk,
          );
          // Donor who manages a monastery still has isMonk == false
          final donorManagerLabels = applyAccountStatusLabels(
            raw,
            isMonk: _donorUser.isMonk,
          );

          expect(
            donationStatusLabel(DonationStatus.pendingReview, monkLabels),
            'စောင့်ဆိုင်းဆဲ',
          );
          expect(
            donationStatusLabel(DonationStatus.pendingReview, donorLabels),
            'လျှောက်ထားဆဲ',
          );
          expect(
            donationStatusLabel(
              DonationStatus.pendingReview,
              donorManagerLabels,
            ),
            'လျှောက်ထားဆဲ',
          );
          expect(
            donationStatusLabel(DonationStatus.accepted, monkLabels),
            'လက်ခံပြီး',
          );
          expect(
            donationStatusLabel(DonationStatus.completed, monkLabels),
            'ကပ်လှူပြီးစီး',
          );
        }
      },
    );
  });

  group('Step 2: ask before accepting', () {
    testWidgets(
      'card quick-accept cancels without request and confirms with one request',
      (tester) async {
        // Arrange
        final adapter = FakeAdapter((r) => ok({'id': 11, 'status': 1}));
        final donation = Donation.fromJson({
          'id': 11,
          'monasterySpaceId': 4,
          'donorId': 7,
          'donorName': 'ဦးအောင်',
          'donationType': 1,
          'status': 0,
        });
        await tester.pumpWidget(
          _wrap(
            DonationCard(
              donation: donation,
              repo: MobileRepository(service(adapter)),
              user: _monkUser,
              mine: const [_ownerMonastery],
              statuses: defaultAccountStatusItems(isMonk: true),
              onChanged: () {},
            ),
          ),
        );

        // Act: tap accept then cancel
        await tester.tap(find.text('လက်ခံမည်'));
        await tester.pumpAndSettle();
        expect(find.text('ဤအလှူကို လက်ခံမည်လား။'), findsOneWidget);
        expect(
          find.text(
            'ဦးအောင် ၏ ဆွမ်း အလှူကို လက်ခံပါမည်။ အလှူရှင်ထံ အသိပေးပါမည်။',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('မလုပ်တော့ပါ'));
        await tester.pumpAndSettle();

        // Assert: cancel sends nothing
        expect(adapter.requests, isEmpty);

        // Act: tap accept then confirm
        await tester.tap(find.text('လက်ခံမည်'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('လက်ခံမည်'),
          ),
        );
        await tester.pumpAndSettle();

        // Assert: confirm sends one request
        expect(adapter.requests, hasLength(1));
        expect(adapter.requests.single.path, '/api/v1/donations/11/review');
      },
    );

    testWidgets('time picker digits fit their box at 320px', (tester) async {
      // Arrange
      await _loadPadauk();
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(const SizedBox.expand()));

      // Act
      showTimePicker(
        context: tester.element(find.byType(SizedBox).first),
        initialTime: const TimeOfDay(hour: 15, minute: 45),
      );
      await tester.pumpAndSettle();

      // Assert: the font's full height, tails included, fits the box
      final digits = find.text('45').evaluate().isEmpty ? '၄၅' : '45';
      final text = find.text(digits).first;
      final style = tester
          .renderObject<RenderParagraph>(
            find.descendant(of: text, matching: find.byType(RichText)),
          )
          .text
          .style!;
      final painter = TextPainter(
        text: TextSpan(
          text: '၃၄၅',
          style: TextStyle(
            fontFamily: style.fontFamily,
            fontSize: style.fontSize,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      addTearDown(painter.dispose);
      final box = tester.getSize(
        find.ancestor(of: text, matching: find.byType(InkWell)).first,
      );
      expect(painter.height, lessThanOrEqualTo(box.height));
    });

    testWidgets('card buttons stay whole on one line at 320px', (tester) async {
      // Arrange
      await _loadPadauk();
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // Act
      await tester.pumpWidget(
        _wrap(
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DonationCard(
                donation: Donation.fromJson({
                  'id': 11,
                  'monasterySpaceId': 4,
                  'donationType': 1,
                  'status': 0,
                }),
                repo: MobileRepository(service(FakeAdapter((_) => ok(null)))),
                user: _monkUser,
                mine: const [_ownerMonastery],
                onChanged: () {},
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: one line, and not shrunk
      for (final label in ['ငြင်းပယ်မည်', 'လက်ခံမည်']) {
        final finder = find.text(label);
        _expectNotClipped(tester, finder);
        expect(
          tester.getRect(finder).width,
          closeTo(tester.getSize(finder).width, 0.01),
        );
      }
    });

    testWidgets(
      'detail page accept omits donor notification sentence without donor account, cancels cleanly, and confirms once',
      (tester) async {
        // Arrange
        final rawDonation = {
          'id': 12,
          'monasterySpaceId': 4,
          'donationType': 1,
          'status': 0,
        };
        final adapter = FakeAdapter((r) {
          if (r.method == 'GET') return ok(rawDonation);
          return ok({...rawDonation, 'status': 1});
        });
        final donation = Donation.fromJson(rawDonation);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: DonationDetailPage(
              donation: donation,
              repo: MobileRepository(service(adapter)),
              user: _monkUser,
              mine: const [_ownerMonastery],
              statuses: defaultAccountStatusItems(isMonk: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Act: cancel on detail page
        await tester.ensureVisible(find.text('လက်ခံမည်'));
        await tester.tap(find.text('လက်ခံမည်'));
        await tester.pumpAndSettle();
        expect(find.text('ဆွမ်း အလှူကို လက်ခံပါမည်။'), findsOneWidget);
        await tester.tap(find.text('မလုပ်တော့ပါ'));
        await tester.pumpAndSettle();

        // Assert: cancel sends no review request
        expect(
          adapter.requests.where((r) => r.path.endsWith('/review')),
          isEmpty,
        );

        // Act: confirm on detail page
        await tester.tap(find.text('လက်ခံမည်'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('လက်ခံမည်'),
          ),
        );
        await tester.pumpAndSettle();

        // Assert: confirm sends one review request
        final reviews = adapter.requests
            .where((r) => r.path.endsWith('/review'))
            .toList();
        expect(reviews, hasLength(1));
        expect(reviews.single.path, '/api/v1/donations/12/review');
      },
    );
  });

  group('Step 4: app time helpers and recurring form payload', () {
    testWidgets(
      '6:00 AM monthly donation sends 06:00:00 and timeZoneOffsetMinutes 390',
      (tester) async {
        // Arrange
        final adapter = FakeAdapter((r) => ok({'id': 99}));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: DonationForm(
              repo: MobileRepository(service(adapter)),
              user: _donorUser,
              mine: const [_ownerMonastery],
              selected: _ownerMonastery,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Act: switch to recurring mode, pick default 6:00 AM pickup time, and submit
        await tester.tap(find.text('လစဉ် ပုံမှန်လှူဒါန်းမည်'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('ကြိုယူချိန်'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('ကြိုယူချိန်'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('ရွေးမည်'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byType(FilledButton),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byType(FilledButton).last);
        await tester.pumpAndSettle();

        // Assert
        final req = adapter.requests.single;
        expect(req.path, '/api/v1/donations/recurring/request');
        expect(req.data['pickupTimeOfDay'], '06:00:00');
        expect(req.data['timeZoneOffsetMinutes'], 390);
      },
    );

    test('noon Myanmar time is detected as >= 12 for food refusal check', () {
      // Arrange: 12:00 PM Myanmar time = 05:30 UTC
      final noonMyanmarUtc = myanmarToUtc(DateTime(2026, 12, 24, 12, 0));
      final beforeNoonUtc = myanmarToUtc(DateTime(2026, 12, 24, 11, 59));

      // Act & Assert
      expect(utcToMyanmar(noonMyanmarUtc).hour, 12);
      expect(utcToMyanmar(beforeNoonUtc).hour, 11);
    });
  });

  group('Step 5: reminder clock times', () {
    testWidgets(
      'profile shows stored 3:30 PM and 10:00 PM unchanged, and clearing sends null',
      (tester) async {
        // Arrange
        SharedPreferences.setMockInitialValues({});
        Get.put(await SharedPreferences.getInstance());
        Get.put(ThemeController());
        final adapter = FakeAdapter((r) {
          if (r.path.endsWith('/settings') && r.method == 'GET') {
            return ok({
              'pickupNotificationTime': '2026-12-13T15:30:00',
              'dropoffNotificationTime': '2026-12-13T22:00:00',
              'pickupTime': '2026-12-13T07:30:00',
              'dropoffTime': '2026-12-13T11:30:00',
            });
          }
          if (r.method == 'GET') {
            return ok({
              'id': _monkUser.id,
              'name': _monkUser.name,
              'phoneNumber': '09111111111',
              'roleId': 2,
            });
          }
          return ok({});
        });
        final api = service(adapter);
        Get.put(api);
        final auth = AuthController(AuthRepository(AuthProvider()))
          ..currentUser.value = _monkUser;

        tester.view.physicalSize = const Size(375, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _wrap(ProfileScreen(repo: MobileRepository(api), auth: auth)),
        );
        await tester.pumpAndSettle();

        // Assert: 3:30 PM and 10:00 PM displayed without +6:30 shift
        expect(find.text(burmeseTime(15, 30)), findsOneWidget);
        expect(find.text(burmeseTime(22, 0)), findsOneWidget);

        // Act: open settings sheet, clear pickupNotificationTime, and save
        await tester.tap(find.byTooltip('အချိန်ပြင်ရန်'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('ရှင်းရန်').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('သိမ်းရန်'));
        await tester.pumpAndSettle();

        // Assert: PUT payload preserves unchanged clock times and clears cleared field
        final putReq = adapter.requests.firstWhere((r) => r.method == 'PUT');
        expect(putReq.data['pickupTime'], isNull);
        expect(putReq.data['pickupNotificationTime'], '2026-12-13T15:30:00Z');
        expect(putReq.data['dropoffNotificationTime'], '2026-12-13T22:00:00Z');
      },
    );
  });

  group('Step 7, 10, 11: calendar order, 320px Myanmar date fit, and legend', () {
    testWidgets(
      'monk calendar puts chips, pending row, calendar, summary, then upcoming; donor omits pending row',
      (tester) async {
        // Arrange
        final today = myanmarToday();
        final adapter = FakeAdapter((r) {
          if (r.path.endsWith('/calendar')) {
            return ok({
              'year': today.year,
              'month': today.month,
              'totalDonationsCount': 1,
              'completedDonationsCount': 1,
              'totalAmount': 0,
              'monasteryBreakdown': [],
              'days': [
                {
                  'day': 1,
                  'date': '${today.year}-${today.month}-01',
                  'donationsCount': 1,
                  'donations': [
                    {
                      'id': 1,
                      'monasterySpaceId': 4,
                      'donationType': 1,
                      'status': 0,
                      'donorName': 'ဦးလှ',
                    },
                  ],
                },
              ],
            });
          }
          if (r.path.endsWith('/upcoming')) return ok(null);
          return ok({'items': []});
        });

        tester.view.physicalSize = const Size(375, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        // Act: Monk view
        await tester.pumpWidget(
          _wrap(
            CalendarScreen(
              repo: MobileRepository(service(adapter)),
              user: _monkUser,
              mine: const [_ownerMonastery],
              statuses: defaultAccountStatusItems(isMonk: true),
              onChanged: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Assert: Monk order
        final chipY = tester.getTopLeft(find.text('အားလုံး')).dy;
        final pendingY = tester.getTopLeft(find.text('စောင့်ဆိုင်းဆဲ (၁)')).dy;
        final calendarY = tester.getTopLeft(find.text('Sun')).dy;
        final summaryY = tester
            .getTopLeft(find.text('ကပ်လှူပြီးစီး စုစုပေါင်းအလှူ'))
            .dy;
        expect(chipY, lessThan(pendingY));
        expect(pendingY, lessThan(calendarY));
        expect(calendarY, lessThan(summaryY));

        // Act: Donor view
        await tester.pumpWidget(
          _wrap(
            CalendarScreen(
              key: const ValueKey('donor'),
              repo: MobileRepository(service(adapter)),
              user: _donorUser,
              mine: const [_ownerMonastery],
              statuses: defaultAccountStatusItems(isMonk: false),
              onChanged: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Assert: Donor has no pending row
        expect(find.text('စောင့်ဆိုင်းဆဲ (၁)'), findsNothing);
      },
    );

    testWidgets(
      'both calendars fit longest Myanmar date (လပြည့်/လကွယ်) at 320px without overflow',
      (tester) async {
        // Arrange: 320px narrow phone screen with the app's real font
        await _loadPadauk();
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final adapter = FakeAdapter((r) {
          if (r.path.endsWith('/calendar')) {
            return ok({
              'year': 2026,
              'month': 12,
              'totalDonationsCount': 0,
              'completedDonationsCount': 0,
              'totalAmount': 0,
              'monasteryBreakdown': [],
              'days': [],
            });
          }
          return ok(null);
        });

        // Act: CalendarScreen at 320px
        await tester.pumpWidget(
          _wrap(
            CalendarScreen(
              repo: MobileRepository(service(adapter)),
              user: _monkUser,
              mine: const [_ownerMonastery],
              statuses: defaultAccountStatusItems(isMonk: true),
              onChanged: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Assert: both month lines wrap instead of being cut off
        for (final line in [
          burmeseMonthYear(myanmarToday()),
          myanmarMonthHeader(myanmarToday()),
        ]) {
          final text = tester.widget<Text>(find.text(line));
          expect((text.maxLines, text.overflow), (null, null), reason: line);
        }

        // Assert: full and new moon names are whole
        _expectNotClipped(tester, find.text('လပြည့်'));
        _expectNotClipped(tester, find.text('လကွယ်'));
        expect(tester.takeException(), isNull);

        // Act: FullCalendarScreen at 320px
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: FullCalendarScreen(
              repo: MobileRepository(service(adapter)),
              user: _monkUser,
              mine: const [_ownerMonastery],
              statuses: defaultAccountStatusItems(isMonk: true),
              initialMonth: DateTime(2026, 12, 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Assert
        _expectNotClipped(tester, find.text('လပြည့်'));
        _expectNotClipped(tester, find.text('လကွယ်'));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('status legend shows four names for monk and donor', (
      tester,
    ) async {
      // Arrange & Act: Monk
      await tester.pumpWidget(
        _wrap(
          CalendarStatusLegend(
            statuses: defaultAccountStatusItems(isMonk: true),
          ),
        ),
      );

      // Assert
      for (final label in const [
        'စောင့်ဆိုင်းဆဲ',
        'လက်ခံပြီး',
        'အချိန်သတ်မှတ်ပြီး',
        'ကပ်လှူပြီးစီး',
      ]) {
        expect(find.text(label), findsOneWidget);
      }

      // Act: Donor
      await tester.pumpWidget(
        _wrap(
          CalendarStatusLegend(
            statuses: defaultAccountStatusItems(isMonk: false),
          ),
        ),
      );

      // Assert
      expect(find.text('လျှောက်ထားဆဲ'), findsOneWidget);
      expect(find.text('စောင့်ဆိုင်းဆဲ'), findsNothing);
    });
  });

  group('Step 12 & 13: Burmese role names and delete overflow menu', () {
    test(
      'roleDisplayName translates four built-ins and keeps custom roles',
      () {
        // Arrange & Act & Assert
        expect(roleDisplayName('Owner'), 'ကျောင်းထိုင်');
        expect(roleDisplayName('Admin'), 'စီမံခန့်ခွဲသူ');
        expect(roleDisplayName('Editor'), 'အယ်ဒီတာ');
        expect(roleDisplayName('Viewer'), 'ကြည့်ရှုသူ');
        expect(roleDisplayName('Accountant'), 'Accountant');
      },
    );

    testWidgets(
      'delete overflow menu is hidden without Space.Delete permission and invite form omits Owner',
      (tester) async {
        // Arrange: viewer without Space.Delete
        var currentPermissions = _viewerMonastery.spacePermissions.toList();
        final adapter = FakeAdapter((r) {
          if (r.path.endsWith('/permissions')) {
            return ok([
              for (final p in currentPermissions) {'name': p},
            ]);
          }
          if (r.path.endsWith('/members/feed')) {
            return ok({'items': [], 'hasNextPage': false});
          }
          if (r.path.endsWith('/roles')) {
            return ok([
              {'id': 1, 'name': 'Owner'},
              {'id': 2, 'name': 'Admin'},
              {'id': 3, 'name': 'Editor'},
              {'id': 4, 'name': 'Viewer'},
            ]);
          }
          return ok({});
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MonasteryDetails(
              monastery: _viewerMonastery,
              repo: MobileRepository(service(adapter)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Assert: overflow menu hidden for viewer
        expect(find.byTooltip('နောက်ထပ် လုပ်ဆောင်ချက်များ'), findsNothing);

        // Act: Owner opens invite sheet
        currentPermissions = _ownerMonastery.spacePermissions.toList();
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('owner'),
            theme: AppTheme.lightTheme,
            home: MonasteryDetails(
              monastery: _ownerMonastery,
              repo: MobileRepository(service(adapter)),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byTooltip('နောက်ထပ် လုပ်ဆောင်ချက်များ'), findsOneWidget);
        await tester.tap(find.text('အဖွဲ့ဝင်ဖိတ်ရန်'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(DropdownButtonFormField<int>));
        await tester.pumpAndSettle();

        // Assert: Burmese built-in roles shown and Owner omitted
        expect(find.text('စီမံခန့်ခွဲသူ'), findsWidgets);
        expect(find.text('အယ်ဒီတာ'), findsWidgets);
        expect(find.text('ကြည့်ရှုသူ'), findsWidgets);
        expect(find.text('ကျောင်းထိုင်'), findsNothing);
      },
    );
  });

  group('Step 14: 12px navigation labels at 320px with large text', () {
    testWidgets('every navigation label is full size at 320px', (tester) async {
      // Arrange
      await _loadPadauk();
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const icons = [Icons.home, Icons.home, Icons.home, Icons.home];

      for (final first in ['ဆွမ်းဇယား', 'ပြက္ခဒိန်']) {
        final labels = [first, 'လှူဒါန်းမှု', 'ကျောင်းတိုက်', 'ပရိုဖိုင်'];
        for (var selected = 0; selected < 4; selected++) {
          // Act
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                bottomNavigationBar: NotchedBottomNavBar(
                  selectedIndex: selected,
                  labels: labels,
                  icons: icons,
                  activeIcons: icons,
                  reduceMotion: true,
                  canCreate: true,
                  createLabel: 'အလှူအသစ်',
                  onTabSelected: (_) {},
                  onCreatePressed: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Assert: painted width equals laid-out width, so nothing shrank
          for (final label in labels) {
            final finder = find.text(label);
            expect(
              tester.getRect(finder).width,
              closeTo(tester.getSize(finder).width, 0.01),
              reason: '$label with tab $selected selected',
            );
          }
        }
      }
    });

    testWidgets(
      'navigation bar renders at 320px with enlarged text without overflow',
      (tester) async {
        // Arrange
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        // Act
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
              child: Scaffold(
                bottomNavigationBar: NotchedBottomNavBar(
                  selectedIndex: 0,
                  labels: const [
                    'ပြက္ခဒိန်',
                    'အလှူများ',
                    'ကျောင်းတိုက်',
                    'ပရိုဖိုင်',
                  ],
                  icons: const [
                    Icons.calendar_month_outlined,
                    Icons.volunteer_activism_outlined,
                    Icons.temple_buddhist_outlined,
                    Icons.person_outline,
                  ],
                  activeIcons: const [
                    Icons.calendar_month,
                    Icons.volunteer_activism,
                    Icons.temple_buddhist,
                    Icons.person,
                  ],
                  reduceMotion: true,
                  canCreate: true,
                  createLabel: 'အလှူအသစ်',
                  onTabSelected: (_) {},
                  onCreatePressed: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Assert
        expect(tester.takeException(), isNull);
      },
    );
  });
}
