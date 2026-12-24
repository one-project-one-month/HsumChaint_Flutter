import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hsum_chaint/features/home/screens/home_screen.dart';
import 'package:hsum_chaint/features/mobile/calendar_screen.dart';
import 'package:hsum_chaint/features/mobile/full_calendar_screen.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart' hide fail;
import 'package:get/get.dart';
import 'package:hsum_chaint/core/theme/app_theme.dart';
import 'package:hsum_chaint/core/theme/theme_controller.dart';
import 'package:hsum_chaint/data/models/mobile_models.dart';
import 'package:hsum_chaint/data/models/user_model.dart';
import 'package:hsum_chaint/data/providers/auth_provider.dart';
import 'package:hsum_chaint/data/repositories/auth_repository.dart';
import 'package:hsum_chaint/data/repositories/mobile_repository.dart';
import 'package:hsum_chaint/features/authentication/controllers/auth_controller.dart';
import 'package:hsum_chaint/features/authentication/screens/forgotpwd_screen.dart';
import 'package:hsum_chaint/features/authentication/screens/mobile_auth_screen.dart';
import 'package:hsum_chaint/features/authentication/screens/otp_screen.dart';
import 'package:hsum_chaint/features/authentication/widgets/auth_common.dart';
import 'package:hsum_chaint/features/mobile/common.dart';
import 'package:hsum_chaint/features/mobile/donation_form.dart';
import 'package:hsum_chaint/features/mobile/donations_screen.dart';
import 'package:hsum_chaint/features/mobile/monasteries_screen.dart';
import 'package:hsum_chaint/features/mobile/notifications_screen.dart';
import 'package:hsum_chaint/features/mobile/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'widget_test.dart'
    show FakeAdapter, ok, fail, service, pagination, session;

final donor = UserModel.fromJson({...session, 'name': 'Donor'});
final monk = UserModel.fromJson({
  ...session,
  'roleId': 2,
  'name': 'Monk',
  'permissions': [
    'Donation.Create',
    'Donation.Review',
    'Donation.Schedule',
    'Donation.Delete',
  ],
});
const mine = [
  Monastery(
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
      'Donation.Cancel',
      'Donation.Delete',
    },
  ),
];

Future<void> fill(WidgetTester tester, String label, String value) async {
  final field = find.widgetWithText(TextFormField, label);
  await tester.scrollUntilVisible(
    field,
    180,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.enterText(field, value);
}

Future<void> submit(WidgetTester tester, String text) async {
  final button = find.widgetWithText(FilledButton, text);
  await tester.scrollUntilVisible(
    button,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> launchForm(
  WidgetTester tester,
  MobileRepository repo,
  UserModel user, {
  void Function(bool)? result,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final saved = await showDonationForm(context, repo, user, mine);
              result?.call(saved);
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() {
    Get.reset();
  });

  testWidgets(
    'one-time donation submits real form payload and returns success',
    (tester) async {
      final adapter = FakeAdapter((_) => ok({'id': 3}));
      var saved = false;
      await launchForm(
        tester,
        MobileRepository(service(adapter)),
        donor,
        result: (v) => saved = v,
      );
      await fill(tester, 'အလှူငွေ (ကျပ်)', '1200');
      await fill(tester, 'အရေအတွက်', '2');
      await submit(tester, 'တင်သွင်းရန်');
      expect(saved, isTrue);
      expect(adapter.requests.single.path, '/api/v1/donations/request');
      expect(adapter.requests.single.data['monasterySpaceId'], 4);
      expect(adapter.requests.single.data['amount'], 1200);
      expect(adapter.requests.single.data['quantity'], 2);
      expect(adapter.requests.single.data['donationType'], 1);
    },
  );

  testWidgets(
    'recurring form validates limits and sends backend series fields',
    (tester) async {
      final adapter = FakeAdapter((_) => ok([]));
      await launchForm(tester, MobileRepository(service(adapter)), donor);
      await tester.tap(find.text('လစဉ် ပုံမှန်လှူဒါန်းမည်'));
      await tester.pumpAndSettle();
      await fill(tester, 'လစဉ် ရက် (၁–၃၁)', '32');
      await fill(tester, 'လအရေအတွက် (၁–၂၄)', '25');
      await submit(tester, 'တင်သွင်းရန်');
      expect(adapter.requests, isEmpty);
      expect(find.text('၁ မှ ၂၄ အတွင်း ဖြည့်ပါ။'), findsOneWidget);
      await fill(tester, 'လစဉ် ရက် (၁–၃၁)', '31');
      await fill(tester, 'လအရေအတွက် (၁–၂၄)', '3');
      await submit(tester, 'တင်သွင်းရန်');
      expect(
        adapter.requests.single.path,
        '/api/v1/donations/recurring/request',
      );
      expect(adapter.requests.single.data['dayOfMonth'], 31);
      expect(adapter.requests.single.data['monthsCount'], 3);
      expect(adapter.requests.single.data.containsKey('startDate'), isTrue);
      expect(
        adapter.requests.single.data.containsKey('pickupTimeOfDay'),
        isTrue,
      );
      expect(adapter.requests.single.data.containsKey('pickupTime'), isFalse);
    },
  );

  testWidgets(
    'manual form requires donor identity and supports batch payload',
    (tester) async {
      final adapter = FakeAdapter((_) => ok([]));
      await launchForm(tester, MobileRepository(service(adapter)), monk);
      await submit(tester, 'တင်သွင်းရန်');
      expect(adapter.requests, isEmpty);
      await fill(tester, 'အလှူရှင်အမည်', 'ဒေါ်မြ');
      final add = find.widgetWithText(
        OutlinedButton,
        'အစုလိုက်စာရင်းထဲ ထည့်ရန်',
      );
      await tester.scrollUntilVisible(
        add,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(add);
      await tester.pumpAndSettle();
      await submit(tester, 'အစုလိုက် ၁ ခု တင်သွင်းရန်');
      expect(adapter.requests.single.path, '/api/v1/donations/batch');
      expect(adapter.requests.single.data['monasterySpaceId'], 4);
      expect(adapter.requests.single.data['donations'], hasLength(1));
      expect(
        adapter.requests.single.data['donations'][0]['donorName'],
        'ဒေါ်မြ',
      );
    },
  );

  testWidgets('failed submission keeps form and permits retry', (tester) async {
    var attempts = 0;
    final adapter = FakeAdapter(
      (_) => ++attempts == 1 ? fail(403, 'Permission denied') : ok({'id': 3}),
    );
    await launchForm(tester, MobileRepository(service(adapter)), donor);
    await submit(tester, 'တင်သွင်းရန်');
    expect(find.text('Permission denied'), findsOneWidget);
    expect(find.byType(DonationForm), findsOneWidget);
    await submit(tester, 'တင်သွင်းရန်');
    expect(attempts, 2);
    expect(find.byType(DonationForm), findsNothing);
  });

  testWidgets('invitation acceptance sends numeric status to backend', (
    tester,
  ) async {
    var accepted = false;
    var changed = false;
    final adapter = FakeAdapter((r) {
      if (r.method == 'POST') {
        accepted = true;
        return ok(true);
      }
      if (r.path.contains('/invitations')) {
        return ok([
          {
            'id': 9,
            'monasterySpaceName': 'ကျောင်းတိုက်',
            'spaceRoleId': 4,
            'status': accepted ? 1 : 0,
          },
        ], pagination: pagination);
      }
      return ok([], pagination: pagination);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonasteriesScreen(
            repo: MobileRepository(service(adapter)),
            user: donor,
            mine: const [],
            onChanged: () => changed = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ဖိတ်ကြားချက်'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('လက်ခံရန်'));
    await tester.pumpAndSettle();
    expect(accepted, isTrue);
    expect(changed, isTrue);
    final request = adapter.requests.singleWhere((r) => r.method == 'POST');
    expect(request.path, '/api/v1/monasteries/invitations/9/respond');
    expect(request.data, {'status': 1});
  });

  testWidgets('profile and settings screens use /api/v1/user routes', (
    tester,
  ) async {
    final adapter = FakeAdapter((r) {
      if (r.path.endsWith('/settings')) return ok({'userId': 7});
      if (r.path.endsWith('/monk-profile')) {
        return ok({'monasteryName': 'ကျောင်း', 'monasteryAddress': 'ရန်ကုန်'});
      }
      if (r.method == 'PUT') return ok(true);
      return ok({'id': 7, 'name': 'Monk', 'phoneNumber': '09123', 'roleId': 2});
    });
    Get.put(service(adapter));
    final auth = AuthController(AuthRepository(AuthProvider()));
    auth.currentUser.value = monk;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileScreen(repo: MobileRepository(Get.find()), auth: auth),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      adapter.requests.map((r) => r.path),
      containsAll([
        '/api/v1/user/7',
        '/api/v1/user/7/settings',
        '/api/v1/user/7/monk-profile',
      ]),
    );
    await tester.tap(find.byTooltip('ပြင်ဆင်ရန်'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'အမည်'),
      'ဆရာတော်',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'သိမ်းရန်'));
    await tester.pumpAndSettle();
    final request = adapter.requests.singleWhere((r) => r.method == 'PUT');
    expect(request.path, '/api/v1/user');
    expect(request.data['id'], 7);
    expect(request.data['roleId'], 2);
    expect(request.data['name'], 'ဆရာတော်');
    expect(auth.currentUser.value!.name, 'ဆရာတော်');
    expect(auth.currentUser.value!.permissions, monk.permissions);
  });

  testWidgets('notifications mark read and refresh unread count', (
    tester,
  ) async {
    var read = false;
    var changed = 0;
    final adapter = FakeAdapter((r) {
      if (r.method == 'PATCH') {
        read = true;
        return ok(true);
      }
      return ok([
        {
          'id': 8,
          'message': 'လှူဒါန်းမှု လက်ခံပြီး',
          'isRead': read,
          'createdAt': '2026-10-23T00:00:00Z',
        },
      ], pagination: pagination);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotificationsScreen(
            repo: MobileRepository(service(adapter)),
            userId: 7,
            onChanged: () => changed++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('လှူဒါန်းမှု လက်ခံပြီး'));
    await tester.pumpAndSettle();
    expect(read, isTrue);
    expect(changed, 1);
    final request = adapter.requests.singleWhere((r) => r.method == 'PATCH');
    expect(request.path, '/api/v1/notifications/read-noti');
    expect(request.data, {'notificationId': 8, 'userId': 7});
  });

  test(
    'refresh completing after logout cannot overwrite a new account session',
    () async {
      // Arrange
      final refreshStarted = Completer<void>();
      final pending = Completer<ResponseBody>();
      final adapter = FakeAdapter((r) {
        if (r.path.endsWith('/refresh-token')) {
          if (!refreshStarted.isCompleted) refreshStarted.complete();
          return pending.future;
        }
        return r.headers['Authorization'] == 'Bearer new-user'
            ? ok(true)
            : fail(401, 'Expired');
      });
      final api = service(adapter)..setSession('old', 'old-refresh', 7);

      // Act
      final oldRequest = api.get('/api/v1/user/7');
      // Install the error expectation before completing the pending refresh.
      final failed = expectLater(oldRequest, throwsA(isA<Exception>()));
      await refreshStarted.future;
      api.clearSession();
      api.setSession('new-user', 'new-user-refresh', 9);
      pending.complete(ok({...session, 'accessToken': 'old-refreshed'}));
      await failed;
      await api.get('/api/v1/user/9');

      // Assert
      expect(adapter.requests.last.headers['Authorization'], 'Bearer new-user');
    },
  );

  testWidgets(
    'OTP resend is a disabled TextButton during countdown and boxes have semantic labels',
    (tester) async {
      // Arrange
      FlutterSecureStorage.setMockInitialValues({});
      final api = service(
        FakeAdapter(
          (_) => ok({
            'id': 7,
            'name': 'Donor',
            'phoneNumber': '09123',
            'roleId': 3,
          }),
        ),
      );
      Get.put(api);
      Get.put(AuthController(AuthRepository(AuthProvider())));

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: OtpVerificationScreen(
            destination: 'test@example.com',
            purpose: 'REGISTER',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Assert
      final resendButton = find.byType(TextButton);
      expect(resendButton, findsOneWidget);
      expect(tester.widget<TextButton>(resendButton).onPressed, isNull);
      for (var i = 1; i <= 6; i++) {
        expect(
          find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label == 'ကုဒ် $i / 6',
          ),
          findsOneWidget,
        );
      }
      await tester.pump(const Duration(seconds: 61));
    },
  );

  testWidgets('auth back buttons have Burmese tooltips', (tester) async {
    // Arrange
    final api = service(
      FakeAdapter(
        (_) =>
            ok({'id': 7, 'name': 'Donor', 'phoneNumber': '09123', 'roleId': 3}),
      ),
    );
    Get.put(api);
    Get.put(AuthController(AuthRepository(AuthProvider())));

    // Act
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            Expanded(
              child: AuthPageHeader(title: 'ခေါင်းစဉ်', onBack: () {}),
            ),
            const Expanded(child: ForgotPasswordPhoneScreen()),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(find.byTooltip('နောက်သို့'), findsNWidgets(2));
  });

  testWidgets('profile theme segments wrap without truncation at 375px width', (
    tester,
  ) async {
    // Arrange
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    Get.put(await SharedPreferences.getInstance());
    Get.put(ThemeController());
    final api = service(
      FakeAdapter(
        (_) =>
            ok({'id': 7, 'name': 'Donor', 'phoneNumber': '09123', 'roleId': 3}),
      ),
    );
    Get.put(api);
    final auth = Get.put(AuthController(AuthRepository(AuthProvider())));
    auth.currentUser.value = donor;
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // Act
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ProfileScreen(repo: MobileRepository(api), auth: auth),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('အသွင်အပြင်'), 200);
    await tester.pumpAndSettle();

    // Assert
    expect(find.byType(SegmentedButton<ThemeMode>), findsOneWidget);
    expect(find.text('စနစ်အတိုင်း'), findsOneWidget);
    expect(find.text('နေ့အလင်း'), findsOneWidget);
    expect(find.text('ညမှောင်'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('friendlyError maps TimeoutException to Burmese message', () {
    // Arrange
    final error = TimeoutException('timed out');

    // Act
    final message = friendlyError(error);

    // Assert
    expect(message, contains('အချိန်ကုန်သွားပါသည်'));
  });

  testWidgets(
    'accessibility guidelines pass on login, donations, and profile',
    (tester) async {
      // Arrange
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      Get.put(await SharedPreferences.getInstance());
      Get.put(ThemeController());
      final api = service(FakeAdapter((_) => ok([], pagination: pagination)));
      Get.put(api);
      final auth = Get.put(AuthController(AuthRepository(AuthProvider())));
      auth.currentUser.value = donor;
      final handle = tester.ensureSemantics();

      try {
        // Act & Assert: Login
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MobileAuthScreen(),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        // Act & Assert: Donations
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DonationsScreen(
                repo: MobileRepository(api),
                user: donor,
                mine: mine,
                onChanged: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        // Act & Assert: Profile
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ProfileScreen(repo: MobileRepository(api), auth: auth),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        handle.dispose();
      }
    },
  );

  testWidgets(
    'monastery member with Space.ViewMembers sees members and backend roles without manage buttons',
    (tester) async {
      final adapter = FakeAdapter((r) {
        if (r.path == '/api/v1/monasteries/4/permissions') {
          return ok([
            {'id': 8, 'name': 'Space.ViewMembers'},
          ]);
        }
        if (r.path == '/api/v1/monasteries/4/roles') {
          return ok([
            {'id': 1, 'name': 'Owner'},
            {'id': 5, 'name': 'Custom Steward'},
          ]);
        }
        if (r.path == '/api/v1/monasteries/4/members/feed') {
          return ok(
            [
              {
                'id': 1,
                'userId': 9,
                'userName': 'U Pyinnya',
                'phoneNumber': '09123456789',
                'monasterySpaceId': 4,
                'spaceRoleId': 5,
                'spaceRoleName': 'Custom Steward',
                'isOwner': false,
              },
            ],
            pagination: {
              'nextCursor': null,
              'hasNextPage': false,
              'pageSize': 15,
            },
          );
        }
        return ok({});
      });

      const memberMonastery = Monastery(
        id: 4,
        name: 'ကျောင်းတိုက်',
        roleId: 5,
        roleName: 'Custom Steward',
        isOwner: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MonasteryDetails(
            repo: MobileRepository(service(adapter)),
            monastery: memberMonastery,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('U Pyinnya'), findsOneWidget);
      expect(find.text('Custom Steward'), findsOneWidget);
      expect(find.text('ပြင်ဆင်ရန်'), findsNothing);
      expect(find.text('အဖွဲ့ဝင်ဖိတ်ရန်'), findsNothing);
      expect(find.text('ကျောင်းတိုက်ဖျက်ရန်'), findsNothing);
    },
  );

  testWidgets('monk pending donation card supports 1-tap quick accept', (
    tester,
  ) async {
    // Arrange
    const testMonastery = Monastery(
      id: 4,
      name: 'ကျောင်းတိုက်',
      spacePermissions: {
        'Donation.Review',
        'Donation.Schedule',
        'Donation.Cancel',
      },
    );
    final adapter = FakeAdapter((_) => ok({'id': 11, 'status': 1}));
    var changed = false;
    final pendingDonation = Donation.fromJson({
      'id': 11,
      'monasterySpaceId': 4,
      'donorId': 2,
      'donorName': 'Ko Donor',
      'donationType': 1,
      'status': 0,
      'amount': 50000,
    });

    // Act
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: DonationCard(
            donation: pendingDonation,
            repo: MobileRepository(service(adapter)),
            user: monk,
            mine: [testMonastery],
            onChanged: () => changed = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('လက်ခံမည်'), findsOneWidget);
    expect(find.text('ငြင်းပယ်မည်'), findsOneWidget);

    await tester.tap(find.text('လက်ခံမည်'));
    await tester.pumpAndSettle();
    expect(find.text('ဤအလှူကို လက်ခံမည်လား။'), findsOneWidget);
    expect(adapter.requests, isEmpty);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('လက်ခံမည်'),
      ),
    );
    await tester.pumpAndSettle();

    expect(adapter.requests.single.path, '/api/v1/donations/11/review');
    expect(adapter.requests.single.data['status'], 1);
    expect(changed, isTrue);
  });

  testWidgets('donation detail opens bottom sheet with 4-step timeline', (
    tester,
  ) async {
    // Arrange
    const testMonastery = Monastery(id: 4, name: 'ကျောင်းတိုက်');
    final adapter = FakeAdapter(
      (_) => ok({
        'id': 12,
        'monasterySpaceId': 4,
        'donorId': 2,
        'donorName': 'Ko Donor',
        'donationType': 1,
        'status': 2,
        'amount': 30000,
      }),
    );
    final scheduledDonation = Donation.fromJson({
      'id': 12,
      'monasterySpaceId': 4,
      'donorId': 2,
      'donorName': 'Ko Donor',
      'donationType': 1,
      'status': 2,
      'amount': 30000,
    });

    // Act
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: DonationCard(
            donation: scheduledDonation,
            repo: MobileRepository(service(adapter)),
            user: donor,
            mine: [testMonastery],
            onChanged: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('လုပ်ဆောင်ချက်များ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('အသေးစိတ် ကြည့်ရန်'));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('အလှူမှတ်တမ်း ၁၂'), findsNWidgets(2));
    expect(find.text('လျှောက်ထားဆဲ'), findsOneWidget);
    expect(find.text('လက်ခံပြီး'), findsOneWidget);
    expect(find.text('အချိန်သတ်မှတ်ပြီး'), findsNWidgets(3));
    expect(find.text('ကပ်လှူပြီးစီး'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('donations screen adapts to 2-column grid on wide viewports', (
    tester,
  ) async {
    // Arrange
    const testMonastery = Monastery(id: 4, name: 'ကျောင်းတိုက်');
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final adapter = FakeAdapter(
      (_) => ok([
        {
          'id': 21,
          'monasterySpaceId': 4,
          'donorId': 2,
          'donorName': 'Donor A',
          'donationType': 1,
          'status': 1,
          'amount': 10000,
        },
        {
          'id': 22,
          'monasterySpaceId': 4,
          'donorId': 2,
          'donorName': 'Donor B',
          'donationType': 0,
          'status': 0,
          'amount': 20000,
        },
      ]),
    );

    // Act
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: DonationsScreen(
            repo: MobileRepository(service(adapter)),
            user: donor,
            mine: [testMonastery],
            onChanged: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Assert: both cards appear side by side at the same Y coordinate.
    final cardA = tester.getTopLeft(find.byKey(const ValueKey(21)));
    final cardB = tester.getTopLeft(find.byKey(const ValueKey(22)));
    expect(cardA.dy, closeTo(cardB.dy, 1));
    expect(cardB.dx, greaterThan(cardA.dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'monk donations screen starts on all monasteries without monasterySpaceId',
    (tester) async {
      // Arrange
      final adapter = FakeAdapter(
        (_) => ok(
          const [],
          pagination: {
            'nextCursor': null,
            'hasNextPage': false,
            'pageSize': 15,
          },
        ),
      );

      // Act
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DonationsScreen(
              repo: MobileRepository(service(adapter)),
              user: monk,
              mine: mine,
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(adapter.requests, isNotEmpty);
      expect(
        adapter.requests.first.queryParameters.containsKey('monasterySpaceId'),
        isFalse,
      );
    },
  );

  testWidgets(
    'notifications navigate by type: donation with monastery text -> /donations, invitation -> /monasteries',
    (tester) async {
      // Arrange
      final navigated = <String>[];
      final adapter = FakeAdapter((req) {
        if (req.path.contains('/notification/feed')) {
          return ok(
            [
              {
                'id': 1,
                'type': 1,
                'title': 'အလှူအသစ်',
                'message': 'ကျောင်းတိုက်သို့ အလှူအသစ်ရောက်ရှိပါသည်',
                'isRead': true,
              },
              {
                'id': 2,
                'type': 0,
                'title': 'ဖိတ်ကြားချက်',
                'message': 'ကျောင်းတိုက်သို့ ဖိတ်ကြားထားပါသည်',
                'isRead': true,
              },
            ],
            pagination: {
              'nextCursor': null,
              'hasNextPage': false,
              'pageSize': 15,
            },
          );
        }
        return ok(null);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: NotificationsScreen(
              repo: MobileRepository(service(adapter)),
              userId: 1,
              onChanged: () {},
              onNavigate: navigated.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('ကျောင်းတိုက်သို့ အလှူအသစ်ရောက်ရှိပါသည်'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ကျောင်းတိုက်သို့ ဖိတ်ကြားထားပါသည်'));
      await tester.pumpAndSettle();

      // Assert
      expect(navigated, ['/donations', '/monasteries']);
    },
  );

  testWidgets(
    'reject button on card opens dedicated reject sheet without accept and sends status 4 with reason',
    (tester) async {
      // Arrange
      final adapter = FakeAdapter((_) => ok(null));
      final donation = Donation.fromJson(const {
        'id': 42,
        'donorId': 1,
        'monasterySpaceId': 4,
        'donationType': 0,
        'status': 0,
        'amount': 10000,
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DonationCard(
              donation: donation,
              mine: mine,
              repo: MobileRepository(service(adapter)),
              user: monk,
              onChanged: () {},
            ),
          ),
        ),
      );

      // Act: open reject sheet and cancel
      await tester.tap(find.widgetWithText(OutlinedButton, 'ငြင်းပယ်မည်'));
      await tester.pumpAndSettle();

      // Assert: no Accept button, then cancel sends nothing
      expect(find.text('အလှူကို ငြင်းပယ်ရန်'), findsOneWidget);
      expect(find.text('လက်ခံရန်'), findsNothing);
      await tester.tap(find.text('မလုပ်တော့ပါ'));
      await tester.pumpAndSettle();
      expect(adapter.requests, isEmpty);

      // Act: open reject sheet, enter reason, confirm
      await tester.tap(find.widgetWithText(OutlinedButton, 'ငြင်းပယ်မည်'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'နေ့ရက် မအားလပ်ပါ');
      await tester.tap(find.widgetWithText(FilledButton, 'ငြင်းပယ်မည်'));
      await tester.pumpAndSettle();

      // Assert: sends status 4 with reason
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.first.data, {
        'status': 4,
        'note': 'နေ့ရက် မအားလပ်ပါ',
      });
    },
  );

  testWidgets(
    'reject button on detail page opens dedicated reject sheet without accept and sends status 4 with reason',
    (tester) async {
      // Arrange
      final adapter = FakeAdapter((req) {
        if (req.method == 'GET') {
          return ok({
            'id': 42,
            'donorId': 1,
            'monasterySpaceId': 4,
            'donationType': 0,
            'status': 0,
            'amount': 10000,
            'note': 'မူလမှတ်ချက်',
          });
        }
        return ok(null);
      });
      final donation = Donation.fromJson(const {
        'id': 42,
        'donorId': 1,
        'monasterySpaceId': 4,
        'donationType': 0,
        'status': 0,
        'amount': 10000,
        'note': 'မူလမှတ်ချက်',
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DonationDetailPage(
            donation: donation,
            mine: mine,
            repo: MobileRepository(service(adapter)),
            user: monk,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Act: open reject sheet and verify note warning & no Accept button
      final rejectBtn = find.widgetWithText(OutlinedButton, 'ငြင်းပယ်မည်');
      await tester.ensureVisible(rejectBtn);
      await tester.tap(rejectBtn);
      await tester.pumpAndSettle();

      expect(find.text('အလှူကို ငြင်းပယ်ရန်'), findsOneWidget);
      expect(find.text('လက်ခံရန်'), findsNothing);
      expect(
        find.text(
          'အကြောင်းရင်း ထည့်သွင်းပါက လက်ရှိ မှတ်ချက်ကို အစားထိုးပါမည်။',
        ),
        findsOneWidget,
      );

      // Cancel sends no review request
      await tester.tap(find.text('မလုပ်တော့ပါ'));
      await tester.pumpAndSettle();
      expect(
        adapter.requests.where((r) => r.path.contains('/review')),
        isEmpty,
      );

      // Re-open, enter reason, and confirm
      await tester.tap(rejectBtn);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ခရီးသွားရန်ရှိပါသည်');
      await tester.tap(find.widgetWithText(FilledButton, 'ငြင်းပယ်မည်'));
      await tester.pumpAndSettle();

      // Assert
      final reviewReqs = adapter.requests
          .where((r) => r.path.contains('/review'))
          .toList();
      expect(reviewReqs, hasLength(1));
      expect(reviewReqs.first.data, {
        'status': 4,
        'note': 'ခရီးသွားရန်ရှိပါသည်',
      });
    },
  );

  testWidgets('bottom nav tabs and + button expose semantics tap action', (
    tester,
  ) async {
    // Arrange
    var tappedIndex = -1;
    var createTapped = false;
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          bottomNavigationBar: NotchedBottomNavBar(
            selectedIndex: 0,
            labels: const [
              'ပြက္ခဒိန်',
              'အလှူများ',
              'ကျောင်းတိုက်',
              'ပရိုဖိုင်',
            ],
            icons: const [
              Icons.calendar_today,
              Icons.volunteer_activism,
              Icons.temple_buddhist_outlined,
              Icons.person_outline,
            ],
            activeIcons: const [
              Icons.calendar_today,
              Icons.volunteer_activism,
              Icons.temple_buddhist,
              Icons.person,
            ],
            reduceMotion: true,
            canCreate: true,
            createLabel: 'အလှူအသစ်တင်ရန်',
            onTabSelected: (i) => tappedIndex = i,
            onCreatePressed: () => createTapped = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Act
    final tabNode = tester.getSemantics(find.bySemanticsLabel('အလှူများ'));
    final createNode = tester.getSemantics(
      find.bySemanticsLabel('အလှူအသစ်တင်ရန်'),
    );
    expect(tabNode.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    expect(
      createNode.getSemanticsData().hasAction(SemanticsAction.tap),
      isTrue,
    );

    tester.semantics.tap(find.semantics.byLabel('အလှူများ'));
    tester.semantics.tap(find.semantics.byLabel('အလှူအသစ်တင်ရန်'));
    await tester.pump();

    // Assert
    expect(tappedIndex, 1);
    expect(createTapped, isTrue);
    handle.dispose();
  });

  testWidgets(
    'calendar hides old dots and dims summary during arrow, month sheet, chip change, and error retry',
    (tester) async {
      // Arrange
      tester.view.physicalSize = const Size(375, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final now = DateTime.now();
      final pendingCompleters = <Completer<ResponseBody>>[];

      ResponseBody monthPayload(int totalCount, int dayNum) => ok({
        'totalDonationsCount': totalCount,
        'totalAmount': totalCount * 10000,
        'days': [
          {
            'day': dayNum,
            'donationsCount': totalCount,
            'donations': [
              {
                'id': dayNum * 10 + totalCount,
                'donorId': 1,
                'monasterySpaceId': 4,
                'donationType': 0,
                'status': 0,
                'amount': 10000,
              },
            ],
          },
        ],
      });

      var calendarCalls = 0;
      final adapter = FakeAdapter((req) {
        if (req.path.contains('upcoming')) return ok(null);
        calendarCalls++;
        if (calendarCalls == 1) {
          return monthPayload(3, 5);
        }
        final c = Completer<ResponseBody>();
        pendingCompleters.add(c);
        return c.future;
      });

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
      expect(find.byType(ShimmerSkeletonList), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      // 1. Arrow next month: stays in place (no skeleton), shows progress bar, dims summary
      await tester.tap(find.byTooltip('နောက်လ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.byType(ShimmerSkeletonList), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      final dimmedSummary = tester.widgetList<AnimatedOpacity>(
        find.byType(AnimatedOpacity),
      );
      expect(dimmedSummary.any((w) => w.opacity < 1.0), isTrue);

      pendingCompleters.removeAt(0).complete(monthPayload(2, 10));
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);

      // 2. Month sheet: open picker, pick another year, confirm -> hides old data while loading
      final nextMonth = DateTime(now.year, now.month + 1);
      await tester.tap(find.text(burmeseMonthYear(nextMonth)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('နောက်နှစ်'));
      await tester.pump();
      await tester.tap(find.text('အတည်ပြုမည်'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(
        tester
            .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
            .any((w) => w.opacity < 1.0),
        isTrue,
      );
      pendingCompleters.removeAt(0).complete(monthPayload(1, 12));
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);

      // 3. Monastery chip change -> hides old data while loading
      await tester.tap(find.widgetWithText(ChoiceChip, 'ကျောင်းတိုက်'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(
        tester
            .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
            .any((w) => w.opacity < 1.0),
        isTrue,
      );
      pendingCompleters.removeAt(0).complete(monthPayload(4, 15));
      await tester.pumpAndSettle();

      // 4. Failed load followed by retry -> retry stays stale (no old dots flashing)
      await tester.tap(find.byTooltip('နောက်လ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      pendingCompleters.removeAt(0).complete(fail(500, 'Server error'));
      await tester.pumpAndSettle();
      expect(find.text('ပြန်လည် ကြိုးစားမည်'), findsOneWidget);

      await tester.tap(find.text('ပြန်လည် ကြိုးစားမည်'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(
        tester
            .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
            .any((w) => w.opacity < 1.0),
        isTrue,
      );
      pendingCompleters.removeAt(0).complete(monthPayload(1, 20));
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
    },
  );

  testWidgets('date and time pickers show Burmese text and themed surfaces', (
    tester,
  ) async {
    // Arrange
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('my'),
          supportedLocales: const [Locale('my'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: theme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => pickDateTime(context),
                child: const Text('Pick'),
              ),
            ),
          ),
        ),
      );

      // Act: open date picker
      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();

      // Assert date picker confirm button and Burmese help text
      expect(find.text('ရွေးမည်'), findsOneWidget);
      expect(find.text('OK'), findsNothing);
      expect(theme.datePickerTheme.backgroundColor, theme.colorScheme.surface);

      // Proceed to time picker
      await tester.tap(find.text('ရွေးမည်'));
      await tester.pumpAndSettle();

      // Assert time picker confirm button and theme surface
      expect(find.text('ရွေးမည်'), findsOneWidget);
      expect(find.text('OK'), findsNothing);
      expect(theme.timePickerTheme.backgroundColor, theme.colorScheme.surface);

      // Dismiss time picker
      await tester.tap(find.text('ရွေးမည်'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets(
    'delete monastery dialog shows monastery name with red button and cancel sends nothing',
    (tester) async {
      // Arrange
      final adapter = FakeAdapter((req) {
        if (req.path.contains('permissions')) {
          return ok(['Space.ViewMembers', 'Space.Delete']);
        }
        if (req.path.contains('/members')) {
          return ok(
            const [],
            pagination: {
              'nextCursor': null,
              'hasNextPage': false,
              'pageSize': 15,
            },
          );
        }
        if (req.path.contains('/roles')) {
          return ok(const []);
        }
        return ok(null);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MonasteryDetails(
            repo: MobileRepository(service(adapter)),
            monastery: mine.first,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Act: open delete dialog
      final deleteBtn = find.text('ကျောင်းတိုက်ဖျက်ရန်');
      await tester.ensureVisible(deleteBtn);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      // Assert: dialog shows monastery name and red confirm button
      expect(
        find.textContaining('ကျောင်းတိုက် ကို ဖျက်လိုက်ပါက'),
        findsOneWidget,
      );
      final confirmBtn = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'ကျောင်းတိုက်ကို ဖျက်မည်'),
      );
      final bg = confirmBtn.style?.backgroundColor?.resolve({});
      expect(bg, AppTheme.lightTheme.colorScheme.error);

      // Act: cancel
      await tester.tap(find.text('မလုပ်တော့ပါ'));
      await tester.pumpAndSettle();

      // Assert: no DELETE request sent
      expect(adapter.requests.where((r) => r.method == 'DELETE'), isEmpty);
    },
  );

  testWidgets(
    'custom backend status name appears in both badge and progress steps',
    (tester) async {
      // Arrange
      final adapter = FakeAdapter(
        (_) => ok({
          'id': 55,
          'donorId': 1,
          'monasterySpaceId': 4,
          'donationType': 0,
          'status': DonationStatus.scheduled,
          'amount': 15000,
        }),
      );
      final customStatuses = [
        const DonationStatusItem(
          id: DonationStatus.pendingReview,
          name: 'PendingReview',
          label: 'စောင့်ဆိုင်းဆဲ',
        ),
        const DonationStatusItem(
          id: DonationStatus.accepted,
          name: 'Accepted',
          label: 'လက်ခံပြီး',
        ),
        const DonationStatusItem(
          id: DonationStatus.scheduled,
          name: 'Scheduled',
          label: 'စိတ်ကြိုက်အချိန်',
        ),
        const DonationStatusItem(
          id: DonationStatus.completed,
          name: 'Completed',
          label: 'ကပ်လှူပြီးစီး',
        ),
      ];
      final donation = Donation.fromJson(const {
        'id': 55,
        'donorId': 1,
        'monasterySpaceId': 4,
        'donationType': 0,
        'status': DonationStatus.scheduled,
        'amount': 15000,
      });

      // Act
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DonationDetailPage(
            donation: donation,
            repo: MobileRepository(service(adapter)),
            user: monk,
            mine: mine,
            statuses: customStatuses,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: custom name appears in both badge and progress timeline
      expect(find.text('စိတ်ကြိုက်အချိန်'), findsNWidgets(2));
    },
  );

  test(
    'fetchStatuses falls back to all six backup names when the request fails',
    () async {
      // Arrange
      final adapter = FakeAdapter((_) => fail(500, 'Server error'));
      final repo = MobileRepository(service(adapter));

      // Act
      final statuses = await repo.fetchStatuses();

      // Assert
      expect(statuses, hasLength(6));
      expect(statuses.map((s) => s.label).toList(), donationStatuses);
    },
  );

  testWidgets(
    'calendar summary card shows completed count only, including 0 for pending-only month',
    (tester) async {
      // Arrange: one donation of each status (0..5), only 1 completed
      final adapterAll = FakeAdapter((req) {
        if (req.path.contains('upcoming')) return ok(null);
        return ok({
          'totalDonationsCount': 6,
          'totalAmount': 95000,
          'completedDonationsCount': 1,
          'days': [
            {
              'day': 5,
              'donationsCount': 6,
              'donations': [
                for (var s = 0; s < 6; s++)
                  {
                    'id': s + 1,
                    'donorId': 1,
                    'monasterySpaceId': 4,
                    'donationType': 0,
                    'status': s,
                    'amount': 10000,
                  },
              ],
            },
          ],
        });
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CalendarScreen(
              repo: MobileRepository(service(adapterAll)),
              user: monk,
              mine: mine,
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      await tester.scrollUntilVisible(
        find.text('ကပ်လှူပြီးစီး စုစုပေါင်းအလှူ'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ကပ်လှူပြီးစီး စုစုပေါင်းအလှူ'), findsOneWidget);
      expect(find.text('၁ ခု'), findsOneWidget);
      expect(find.textContaining('၉၅,၀၀၀'), findsNothing);

      // Arrange: pending-only month
      final adapterPending = FakeAdapter((req) {
        if (req.path.contains('upcoming')) return ok(null);
        return ok({
          'totalDonationsCount': 2,
          'totalAmount': 20000,
          'completedDonationsCount': 0,
          'days': [
            {
              'day': 6,
              'donationsCount': 2,
              'donations': [
                {
                  'id': 11,
                  'donorId': 1,
                  'monasterySpaceId': 4,
                  'donationType': 0,
                  'status': DonationStatus.pendingReview,
                  'amount': 10000,
                },
              ],
            },
          ],
        });
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CalendarScreen(
              key: const ValueKey('pending-only'),
              repo: MobileRepository(service(adapterPending)),
              user: monk,
              mine: mine,
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('၀ ခု'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('၀ ခု'), findsWidgets);
    },
  );

  testWidgets(
    'day screen and monastery breakdown agree on completed count and sort by count',
    (tester) async {
      // Arrange: Monastery 4 has 2 completed (10,000 total), Monastery 5 has 1 completed (50,000 total)
      final donations = [
        Donation.fromJson(const {
          'id': 1,
          'donorId': 1,
          'monasterySpaceId': 4,
          'donationType': 0,
          'status': DonationStatus.completed,
          'amount': 5000,
        }),
        Donation.fromJson(const {
          'id': 2,
          'donorId': 1,
          'monasterySpaceId': 4,
          'donationType': 0,
          'status': DonationStatus.completed,
          'amount': 5000,
        }),
        Donation.fromJson(const {
          'id': 3,
          'donorId': 1,
          'monasterySpaceId': 5,
          'donationType': 0,
          'status': DonationStatus.completed,
          'amount': 50000,
        }),
      ];
      final summary = CalendarSummary(
        3,
        60000,
        const [],
        completedCount: 3,
        monasteryBreakdown: const [
          MonasteryBreakdown(
            monasterySpaceId: 5,
            monasteryName: 'ကျောင်းငယ်',
            completedCount: 1,
            completedAmount: 50000,
          ),
          MonasteryBreakdown(
            monasterySpaceId: 4,
            monasteryName: 'ကျောင်းကြီး',
            completedCount: 2,
            completedAmount: 10000,
          ),
        ],
      );
      final adapter = FakeAdapter((_) => ok(null));
      final repo = MobileRepository(service(adapter));

      // Act: DayDonationsScreen
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DayDonationsScreen(
            date: DateTime(2026, 12, 17),
            donations: donations,
            repo: repo,
            user: monk,
            mine: mine,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert DayDonationsScreen
      expect(find.text('ဤနေ့ ကပ်လှူပြီးစီး အလှူ'), findsOneWidget);
      expect(find.text('၃ ခု'), findsWidgets);

      // Act: MonasteryBreakdownScreen
      const breakdownMine = [
        Monastery(id: 4, name: 'ကျောင်းကြီး'),
        Monastery(id: 5, name: 'ကျောင်းငယ်'),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MonasteryBreakdownScreen(
            month: DateTime(2026, 12),
            summary: summary,
            completedDonations: donations,
            repo: repo,
            user: monk,
            mine: breakdownMine,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert MonasteryBreakdownScreen: 3 total, and ကျောင်းကြီး (count 2) comes before ကျောင်းငယ် (count 1)
      expect(find.text('ကပ်လှူပြီးစီး စုစုပေါင်းအလှူ'), findsOneWidget);
      expect(find.text('၃ ခု'), findsWidgets);
      final bigY = tester.getTopLeft(find.text('ကျောင်းကြီး').last).dy;
      final smallY = tester.getTopLeft(find.text('ကျောင်းငယ်').last).dy;
      expect(bigY, lessThan(smallY));
    },
  );

  testWidgets(
    'monk hides heading create button, donor keeps it, and filter button says ကျောင်းတိုက်များ',
    (tester) async {
      // Arrange
      final adapter = FakeAdapter(
        (_) => ok(
          const [],
          pagination: {
            'nextCursor': null,
            'hasNextPage': false,
            'pageSize': 15,
          },
        ),
      );
      final repo = MobileRepository(service(adapter));

      // Act: monk
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DonationsScreen(
              repo: repo,
              user: monk,
              mine: mine,
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: monk sees filter 'ကျောင်းတိုက်များ' and no heading create button
      expect(find.text('ကျောင်းတိုက်များ'), findsOneWidget);
      expect(find.text('ဆွမ်းစာရင်းသွင်းရန်'), findsNothing);
      expect(find.text('လှူဒါန်းရန်'), findsNothing);

      // Act: donor
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DonationsScreen(
              key: const ValueKey('donor-donations'),
              repo: repo,
              user: donor,
              mine: mine,
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: donor sees 'လှူဒါန်းရန်' and 'ကျောင်းတိုက်များ'
      expect(find.text('လှူဒါန်းရန်'), findsOneWidget);
      expect(find.text('ကျောင်းတိုက်များ'), findsOneWidget);
    },
  );

  testWidgets(
    'back-to-top button appears after 3 donations and jumps to top in 1 and 2 columns',
    (tester) async {
      final items = [
        for (var i = 1; i <= 14; i++)
          {
            'id': i,
            'donorId': 1,
            'monasterySpaceId': 4,
            'donationType': 0,
            'status': DonationStatus.accepted,
            'amount': 10000,
          },
      ];
      final adapter = FakeAdapter(
        (_) => ok(
          items,
          pagination: {
            'nextCursor': null,
            'hasNextPage': false,
            'pageSize': 15,
          },
        ),
      );
      final repo = MobileRepository(service(adapter));

      for (final size in [const Size(390, 800), const Size(1200, 800)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DonationsScreen(
                key: ValueKey(size),
                repo: repo,
                user: donor,
                mine: mine,
                onChanged: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('အပေါ်ဆုံးသို့ ပြန်သွားရန်'), findsNothing);

        final list = find.byType(ListView);
        await tester.drag(list, const Offset(0, -1200));
        await tester.pumpAndSettle();

        final fab = find.byTooltip('အပေါ်ဆုံးသို့ ပြန်သွားရန်');
        expect(fab, findsOneWidget);

        await tester.tap(fab);
        await tester.pumpAndSettle();

        expect(find.byTooltip('အပေါ်ဆုံးသို့ ပြန်သွားရန်'), findsNothing);
        final scrollable = tester.widget<ListView>(list);
        expect(scrollable.controller?.offset ?? 0, 0);
      }
    },
  );

  testWidgets(
    'pending donation menu shows cancel and delete second lines without overflow at 375px 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(375, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final adapter = FakeAdapter((_) => ok(null));
      final donation = Donation.fromJson(const {
        'id': 88,
        'donorId': 7,
        'monasterySpaceId': 4,
        'donationType': 0,
        'status': DonationStatus.pendingReview,
        'amount': 10000,
      });
      final monkWithCancel = UserModel.fromJson({
        ...session,
        'roleId': 2,
        'name': 'Monk',
        'permissions': [
          'Donation.Create',
          'Donation.Review',
          'Donation.Schedule',
          'Donation.Cancel',
          'Donation.Delete',
        ],
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2.0)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: DonationCard(
                donation: donation,
                repo: MobileRepository(service(adapter)),
                user: monkWithCancel,
                mine: mine,
                onChanged: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('လုပ်ဆောင်ချက်များ'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('မှတ်တမ်းကို အပြီးဖယ်ရှားရန်'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('အလှူကို ပယ်ဖျက်ရန်'), findsOneWidget);
      expect(find.text('မှတ်တမ်း ဆက်လက်ကျန်ရှိမည်'), findsOneWidget);
      expect(find.text('မှတ်တမ်းကို အပြီးဖယ်ရှားရန်'), findsOneWidget);
      expect(find.text('ပြန်လည်ရယူ၍ မရပါ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'delete confirmation dialog states record cannot be undone and cancel sends nothing',
    (tester) async {
      final adapter = FakeAdapter((_) => ok(null));
      final donation = Donation.fromJson(const {
        'id': 99,
        'donorId': 1,
        'monasterySpaceId': 4,
        'donationType': 0,
        'status': DonationStatus.pendingReview,
        'amount': 10000,
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: DonationCard(
                donation: donation,
                repo: MobileRepository(service(adapter)),
                user: monk,
                mine: mine,
                onChanged: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('လုပ်ဆောင်ချက်များ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('မှတ်တမ်းကို အပြီးဖယ်ရှားရန်'));
      await tester.pumpAndSettle();

      expect(find.text('မှတ်တမ်းကို အပြီးဖယ်ရှားမည်လား။'), findsOneWidget);
      expect(find.textContaining('ပြန်လည်ရယူ၍ မရပါ'), findsOneWidget);

      await tester.tap(find.text('မလုပ်တော့ပါ'));
      await tester.pumpAndSettle();

      expect(adapter.requests, isEmpty);
    },
  );

  testWidgets(
    'calendar shows per-status dots, scheduled tint, 4-status legend, no dot for rejected, and no overflow at 375px 100%/200%',
    (tester) async {
      final adapter = FakeAdapter((req) {
        if (req.path.contains('upcoming')) return ok(null);
        return ok({
          'totalDonationsCount': 3,
          'totalAmount': 30000,
          'completedDonationsCount': 1,
          'days': [
            {
              'day': 6,
              'donationsCount': 2,
              'donations': [
                {
                  'id': 1,
                  'donorId': 1,
                  'monasterySpaceId': 4,
                  'donationType': 0,
                  'status': DonationStatus.scheduled,
                  'amount': 10000,
                },
                {
                  'id': 2,
                  'donorId': 1,
                  'monasterySpaceId': 4,
                  'donationType': 0,
                  'status': DonationStatus.completed,
                  'amount': 10000,
                },
              ],
            },
            {
              'day': 7,
              'donationsCount': 1,
              'donations': [
                {
                  'id': 3,
                  'donorId': 1,
                  'monasterySpaceId': 4,
                  'donationType': 0,
                  'status': DonationStatus.rejected,
                  'amount': 10000,
                },
              ],
            },
          ],
        });
      });

      for (final scale in [1.0, 2.0]) {
        tester.view.physicalSize = const Size(375, 812);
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
            home: Scaffold(
              body: CalendarScreen(
                key: ValueKey(scale),
                repo: MobileRepository(service(adapter)),
                user: monk,
                mine: mine,
                onChanged: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        if (scale == 1.0) {
          // Bottom link replaces the status legend on the calendar card
          expect(find.text('ပြက္ခဒိန်အပြည့်ကြည့်ရန် ›'), findsOneWidget);

          // Day 6 semantics label includes both scheduled and completed counts
          final day6Node = find.bySemanticsLabel(
            RegExp(r'အချိန်သတ်မှတ်ပြီး ၁ ခု၊ ကပ်လှူပြီးစီး ၁ ခု'),
          );
          expect(day6Node, findsOneWidget);

          // Day 6 cell has scheduled tint (#EFF6FF) and 2 dots (scheduled #2563EB, completed #166534)
          final day6Material = tester.widget<Material>(
            find
                .descendant(of: day6Node, matching: find.byType(Material))
                .first,
          );
          expect(day6Material.color, const Color(0xFFEFF6FF));

          final day6Dots = tester
              .widgetList<Container>(
                find.descendant(of: day6Node, matching: find.byType(Container)),
              )
              .where((c) {
                final d = c.decoration;
                return d is BoxDecoration && d.shape == BoxShape.circle;
              })
              .toList();
          expect(day6Dots, hasLength(2));

          // Day 7 (rejected only) shows no dot
          final day7Node = find.bySemanticsLabel(
            RegExp(r'၇ .* · ၁ လှူဒါန်းမှု'),
          );
          expect(day7Node, findsOneWidget);
          final day7Dots = tester
              .widgetList<Container>(
                find.descendant(of: day7Node, matching: find.byType(Container)),
              )
              .where((c) {
                final d = c.decoration;
                return d is BoxDecoration && d.shape == BoxShape.circle;
              })
              .toList();
          expect(day7Dots, isEmpty);
        }
      }
    },
  );

  testWidgets('monastery breakdown bars both use theme primary colour', (
    tester,
  ) async {
    final summary = CalendarSummary(
      3,
      30000,
      const [],
      completedCount: 3,
      monasteryBreakdown: const [
        MonasteryBreakdown(
          monasterySpaceId: 4,
          monasteryName: 'ကျောင်းကြီး',
          completedCount: 2,
          completedAmount: 20000,
        ),
        MonasteryBreakdown(
          monasterySpaceId: 5,
          monasteryName: 'ကျောင်းငယ်',
          completedCount: 1,
          completedAmount: 10000,
        ),
      ],
    );
    final adapter = FakeAdapter((_) => ok(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MonasteryBreakdownScreen(
          month: DateTime(2026, 12),
          summary: summary,
          completedDonations: const [],
          repo: MobileRepository(service(adapter)),
          user: monk,
          mine: const [
            Monastery(id: 4, name: 'ကျောင်းကြီး'),
            Monastery(id: 5, name: 'ကျောင်းငယ်'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final bars = tester.widgetList<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bars, hasLength(2));
    for (final bar in bars) {
      final barColor =
          (bar.valueColor as AlwaysStoppedAnimation<Color>?)?.value ??
          bar.color;
      expect(barColor, AppTheme.lightTheme.colorScheme.primary);
    }
  });

  testWidgets(
    'monk UI hides cancelled donations and cancelled status filter while donor keeps them',
    (tester) async {
      // Arrange
      final adapter = FakeAdapter(
        (_) => ok(
          const [
            {
              'id': 201,
              'donorId': 7,
              'donorName': 'ဒါယကာ ၁',
              'monasterySpaceId': 4,
              'donationType': 0,
              'status': DonationStatus.scheduled,
              'amount': 10000,
            },
            {
              'id': 202,
              'donorId': 7,
              'donorName': 'ဒါယကာ ၂',
              'monasterySpaceId': 4,
              'donationType': 0,
              'status': DonationStatus.cancelled,
              'amount': 20000,
            },
          ],
          pagination: {
            'nextCursor': null,
            'hasNextPage': false,
            'pageSize': 15,
          },
        ),
      );

      // Act: Monk DonationsScreen
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DonationsScreen(
              repo: MobileRepository(service(adapter)),
              user: monk,
              mine: const [Monastery(id: 4, name: 'မဟာစည်ကျောင်း')],
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: Monk sees scheduled donation, not cancelled donation
      expect(find.textContaining('ဒါယကာ ၁'), findsOneWidget);
      expect(find.textContaining('ဒါယကာ ၂'), findsNothing);
      expect(find.text('ရုပ်သိမ်းပြီး'), findsNothing);

      // Act: Open monk filter sheet and status dropdown
      await tester.tap(find.text('ကျောင်းတိုက်များ'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<int>).last);
      await tester.pumpAndSettle();
      expect(find.text('ရုပ်သိမ်းပြီး'), findsNothing);

      // Close dropdown & sheet
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('ပိတ်ရန်'));
      await tester.pumpAndSettle();

      // Act: Donor DonationsScreen
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DonationsScreen(
              key: const ValueKey('donor'),
              repo: MobileRepository(service(adapter)),
              user: UserModel.fromJson(session),
              mine: const [Monastery(id: 4, name: 'မဟာစည်ကျောင်း')],
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert: Donor still sees cancelled donation
      expect(find.textContaining('ဒါယကာ ၁'), findsOneWidget);
      expect(find.textContaining('ဒါယကာ ၂'), findsOneWidget);
      expect(find.text('ရုပ်သိမ်းပြီး'), findsOneWidget);
    },
  );

  testWidgets(
    'monk FullCalendarScreen hides cancelled donations from day details',
    (tester) async {
      // Arrange
      final summary = CalendarSummary(2, 30000, [
        {
          'day': 5,
          'donationsCount': 2,
          'donations': [
            {
              'id': 301,
              'donorId': 7,
              'donorName': 'ဒါယကာ ၁',
              'monasterySpaceId': 4,
              'donationType': 0,
              'status': DonationStatus.scheduled,
              'amount': 10000,
            },
            {
              'id': 302,
              'donorId': 7,
              'donorName': 'ဒါယကာ ၂',
              'monasterySpaceId': 4,
              'donationType': 0,
              'status': DonationStatus.cancelled,
              'amount': 20000,
            },
          ],
        },
      ]);

      // Act
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: FullCalendarScreen(
            repo: MobileRepository(service(FakeAdapter((_) => ok(null)))),
            user: monk,
            mine: const [Monastery(id: 4, name: 'မဟာစည်ကျောင်း')],
            initialMonth: DateTime(2026, 12),
            initialDay: 5,
            initialSummary: summary,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('၁ ခု'), findsWidgets);
      expect(find.text('ရုပ်သိမ်းပြီး'), findsNothing);
      expect(find.textContaining('ဒါယကာ ၂'), findsNothing);
      expect(find.textContaining('ဒါယကာ ၁'), findsOneWidget);
    },
  );
}
