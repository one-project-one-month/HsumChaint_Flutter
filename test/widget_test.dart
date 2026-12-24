import 'package:intl/date_symbol_data_local.dart';
import 'package:hsum_chaint/core/navigation/app_router.dart';
import 'package:hsum_chaint/core/theme/theme_controller.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hsum_chaint/data/models/mobile_models.dart';
import 'package:hsum_chaint/data/models/user_model.dart';
import 'package:hsum_chaint/data/providers/auth_provider.dart';
import 'package:hsum_chaint/data/repositories/auth_repository.dart';
import 'package:hsum_chaint/data/repositories/mobile_repository.dart';
import 'package:hsum_chaint/data/services/api_service.dart';
import 'package:hsum_chaint/features/authentication/controllers/auth_controller.dart';
import 'package:hsum_chaint/features/home/screens/home_screen.dart';
import 'package:hsum_chaint/features/mobile/donation_form.dart';
import 'package:hsum_chaint/features/mobile/donations_screen.dart';
import 'package:hsum_chaint/features/mobile/common.dart';
import 'package:hsum_chaint/main.dart';

class FakeAdapter implements HttpClientAdapter {
  final FutureOr<ResponseBody> Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  FakeAdapter(this.respond);
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody ok(dynamic data, {Json? pagination}) => ResponseBody.fromString(
  jsonEncode({
    'isSuccess': true,
    'message': 'Success',
    'data': data,
    'pagination': ?pagination,
  }),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);
ResponseBody fail(int status, String message) => ResponseBody.fromString(
  jsonEncode({'isSuccess': false, 'message': message}),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);
Json get pagination => {
  'pageNumber': 1,
  'pageSize': 10,
  'totalCount': 0,
  'totalPages': 0,
};
Json get session => {
  'id': 7,
  'roleId': 3,
  'roleName': 'User',
  'permissions': ['Donation.View', 'Donation.Create', 'Donation.Cancel'],
  'accessToken': 'access',
  'refreshToken': 'refresh',
};
ApiService service(FakeAdapter adapter) => ApiService(
  client: Dio(BaseOptions(baseUrl: 'https://test.local'))
    ..httpClientAdapter = adapter,
);

void main() {
  setUpAll(() => initializeDateFormatting('my'));
  tearDown(() {
    Get.reset();
  });

  test(
    'login unwraps backend Result, loads profile, and sets bearer token',
    () async {
      final adapter = FakeAdapter((request) {
        if (request.path == '/api/v1/auth/login') return ok(session);
        expect(request.path, '/api/v1/user/7');
        expect(request.headers['Authorization'], 'Bearer access');
        return ok({
          'id': 7,
          'name': 'အလှူရှင်',
          'phoneNumber': '09123',
          'roleId': 3,
        });
      });
      Get.put(service(adapter));
      final repo = AuthRepository(AuthProvider());
      final (failure, user) = await repo.login('donor@example.com', 'secret');
      expect(failure, isNull);
      expect(user!.name, 'အလှူရှင်');
      expect(user.isDonor, isTrue);
      expect(user.can('Donation.Create'), isTrue);
      expect(adapter.requests.first.data, {
        'email': 'donor@example.com',
        'password': 'secret',
      });
    },
  );

  test(
    'register uses dedicated donor and monk endpoints without roleId',
    () async {
      final adapter = FakeAdapter((request) => ok(null));
      Get.put(service(adapter));
      final provider = AuthProvider();
      await provider.signupUser(
        email: 'donor@example.com',
        phone: '09',
        username: 'Donor',
        password: 'secret',
      );
      await provider.signupMonk(
        email: 'monk@example.com',
        phone: '08',
        username: 'Monk',
        password: 'secret',
        monasteryName: 'ကျောင်း',
        monasteryAddress: 'ရန်ကုန်',
      );
      expect(adapter.requests[0].path, '/api/v1/auth/register/donor');
      expect(adapter.requests[0].data.containsKey('roleId'), isFalse);
      expect(adapter.requests[0].data['email'], 'donor@example.com');
      expect(adapter.requests[1].path, '/api/v1/auth/register/monk');
      expect(adapter.requests[1].data.containsKey('roleId'), isFalse);
      expect(adapter.requests[1].data['email'], 'monk@example.com');
      expect(adapter.requests[1].data['monasteryName'], 'ကျောင်း');
      expect(adapter.requests[1].data.containsKey('monastery_name'), isFalse);
    },
  );

  test('register with otp includes otp in payload', () async {
    final adapter = FakeAdapter((request) => ok(null));
    Get.put(service(adapter));
    final provider = AuthProvider();
    await provider.signupUser(
      email: 'donor@example.com',
      username: 'Donor',
      password: 'secret',
      otp: '123456',
    );
    expect(adapter.requests[0].path, '/api/v1/auth/register/donor');
    expect(adapter.requests[0].data['otp'], '123456');
  });

  test(
    'registration auto-login unwraps session and establishes user',
    () async {
      final adapter = FakeAdapter((request) {
        if (request.path == '/api/v1/auth/register/donor') return ok(session);
        expect(request.path, '/api/v1/user/7');
        expect(request.headers['Authorization'], 'Bearer access');
        return ok({
          'id': 7,
          'name': 'အလှူရှင်သစ်',
          'email': 'newdonor@example.com',
          'roleId': 3,
        });
      });
      Get.put(service(adapter));
      final repo = AuthRepository(AuthProvider());
      final (failure, user) = await repo.signupUser(
        email: 'newdonor@example.com',
        username: 'အလှူရှင်သစ်',
        password: 'secret',
        otp: '123456',
      );
      expect(failure, isNull);
      expect(user, isNotNull);
      expect(user!.name, 'အလှူရှင်သစ်');
      expect(user.token, 'access');
    },
  );

  test(
    'requestRegisterOtp and forgotPassword send only destination without channel or purpose',
    () async {
      final adapter = FakeAdapter((_) => ok(null));
      Get.put(service(adapter));
      final provider = AuthProvider();

      await provider.requestRegisterOtp('register@example.com');
      await provider.forgotPassword('forgot@example.com');

      expect(adapter.requests[0].path, '/api/v1/auth/register/request-otp');
      expect(adapter.requests[0].data, {'destination': 'register@example.com'});
      expect(adapter.requests[1].path, '/api/v1/auth/forgot-password');
      expect(adapter.requests[1].data, {'destination': 'forgot@example.com'});
    },
  );

  test(
    'AuthController resendOtp routes REGISTER to register/request-otp and RESET_PASSWORD to forgot-password',
    () async {
      Get.testMode = true;
      try {
        final adapter = FakeAdapter((_) => ok(null));
        Get.put(service(adapter));
        final controller = AuthController(AuthRepository(AuthProvider()));

        await controller.resendOtp(
          destination: 'reg@example.com',
          purpose: 'REGISTER',
        );
        await controller.resendOtp(
          destination: 'reset@example.com',
          purpose: 'RESET_PASSWORD',
        );

        expect(adapter.requests[0].path, '/api/v1/auth/register/request-otp');
        expect(adapter.requests[0].data, {'destination': 'reg@example.com'});
        expect(adapter.requests[1].path, '/api/v1/auth/forgot-password');
        expect(adapter.requests[1].data, {'destination': 'reset@example.com'});
      } finally {
        Get.testMode = false;
      }
    },
  );

  test('admin accounts are not admitted to mobile', () async {
    final adapter = FakeAdapter((_) => ok({...session, 'roleId': 1}));
    Get.put(service(adapter));
    final (failure, user) = await AuthRepository(
      AuthProvider(),
    ).login('admin@example.com', 'secret');
    expect(failure, isNotNull);
    expect(user, isNull);
    expect(adapter.requests, hasLength(1));
  });

  test(
    'list and search feeds use different paths and keyword parameter',
    () async {
      final adapter = FakeAdapter(
        (_) => ok(
          [],
          pagination: {
            'nextCursor': null,
            'hasNextPage': false,
            'pageSize': 15,
          },
        ),
      );
      final repo = MobileRepository(service(adapter));
      await repo.monasteriesFeed();
      await repo.monasteriesFeed(keyword: '  Yangon  ', lastId: 2);
      await repo.monasteriesFeed(keyword: ' ');
      expect(adapter.requests[0].path, '/api/v1/monasteries/feed');
      expect(
        adapter.requests[0].queryParameters.containsKey('keyword'),
        isFalse,
      );
      expect(adapter.requests[1].path, '/api/v1/monasteries/search/feed');
      expect(adapter.requests[1].queryParameters['keyword'], 'Yangon');
      expect(adapter.requests[1].queryParameters['lastId'], 2);
      expect(adapter.requests[2].path, '/api/v1/monasteries/feed');
    },
  );

  test(
    'all joined monasteries are loaded across cursor pages and hydrated with permissions',
    () async {
      final adapter = FakeAdapter((r) {
        if (r.path.endsWith('/permissions')) {
          return ok([
            {
              'id': 8,
              'name': 'Space.ViewMembers',
              'description': 'View members',
            },
          ]);
        }
        final lastId = r.queryParameters['lastId'];
        final id = lastId == null ? 1 : 2;
        return ok(
          [
            {
              'id': id,
              'monasteryName': 'Space $id',
              'currentUserRoleId': 4,
              'currentUserRoleName': 'Viewer',
            },
          ],
          pagination: {
            'nextCursor': lastId == null ? 1 : null,
            'hasNextPage': lastId == null,
            'pageSize': 50,
          },
        );
      });
      final spaces = await MobileRepository(service(adapter)).allMine();
      expect(spaces.map((m) => m.id), [1, 2]);
      expect(spaces.first.roleName, 'Viewer');
      expect(spaces.first.hasSpacePermission('Space.ViewMembers'), isTrue);
      expect(spaces.first.hasSpacePermission('Donation.Review'), isFalse);
      expect(adapter.requests.first.path, '/api/v1/monasteries/mine/feed');
    },
  );

  test('spaceRoles repository method maps backend roles', () async {
    final adapter = FakeAdapter(
      (_) => ok([
        {'id': 1, 'name': 'Owner', 'description': 'Space owner'},
        {'id': 5, 'name': 'Custom Steward', 'description': 'Custom role'},
      ]),
    );
    final roles = await MobileRepository(service(adapter)).spaceRoles(10);
    expect(roles.map((r) => (r.id, r.name)), [
      (1, 'Owner'),
      (5, 'Custom Steward'),
    ]);
    expect(adapter.requests.single.path, '/api/v1/monasteries/10/roles');
  });

  test(
    'cursor-based feed repository methods map routes and query parameters correctly',
    () async {
      final adapter = FakeAdapter(
        (r) => ResponseBody.fromString(
          jsonEncode({
            'isSuccess': true,
            'message': 'Success',
            'data': [
              {
                'id': 10,
                'monasteryName': 'Feed Monastery',
                'monasterySpaceId': 1,
                'donationType': 1,
                'status': 2,
              },
            ],
            'pagination': {
              'nextCursor': 10,
              'hasNextPage': true,
              'pageSize': 15,
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );
      final repo = MobileRepository(service(adapter));

      final mFeed = await repo.monasteriesFeed(pageSize: 15);
      expect(mFeed.items.single.name, 'Feed Monastery');
      expect(mFeed.nextCursor, 10);
      expect(mFeed.hasNextPage, isTrue);
      expect(adapter.requests.last.path, '/api/v1/monasteries/feed');
      expect(adapter.requests.last.queryParameters['pageSize'], 15);

      await repo.monasteriesFeed(keyword: 'Mandalay', lastId: 10);
      expect(adapter.requests.last.path, '/api/v1/monasteries/search/feed');
      expect(adapter.requests.last.queryParameters['keyword'], 'Mandalay');
      expect(adapter.requests.last.queryParameters['lastId'], 10);

      await repo.monasteriesFeed(mine: true, lastId: 10);
      expect(adapter.requests.last.path, '/api/v1/monasteries/mine/feed');

      final dFeed = await repo.donationsFeed(
        lastId: 5,
        monasteryId: 1,
        status: 2,
      );
      expect(dFeed.items.single.id, 10);
      expect(adapter.requests.last.path, '/api/v1/donations/feed');
      expect(adapter.requests.last.queryParameters['lastId'], 5);
      expect(adapter.requests.last.queryParameters['monasterySpaceId'], 1);
      expect(adapter.requests.last.queryParameters['status'], 2);

      await repo.notificationsFeed(7, lastId: 10);
      expect(adapter.requests.last.path, '/api/v1/user/7/notification/feed');
      expect(adapter.requests.last.queryParameters['lastId'], 10);

      await repo.invitationsFeed(7, lastId: 10);
      expect(adapter.requests.last.path, '/api/v1/user/7/invitations/feed');
      expect(adapter.requests.last.queryParameters['lastId'], 10);

      await repo.membersFeed(4, lastId: 10);
      expect(adapter.requests.last.path, '/api/v1/monasteries/4/members/feed');
      expect(adapter.requests.last.queryParameters['lastId'], 10);
    },
  );

  test(
    'calendar scope and recurring payload follow backend contracts',
    () async {
      final adapter = FakeAdapter(
        (r) => r.path.endsWith('/calendar')
            ? ok({
                'year': 2026,
                'month': 10,
                'totalDonationsCount': 1,
                'totalAmount': 300,
                'days': [
                  {
                    'day': 23,
                    'date': '2026-10-23',
                    'donationsCount': 1,
                    'donations': [],
                  },
                ],
              })
            : ok([]),
      );
      final repo = MobileRepository(service(adapter));
      final summary = await repo.calendar(
        DateTime(2026, 10),
        monasteryId: 4,
        status: 2,
      );
      expect(summary.count, 1);
      expect(adapter.requests.first.queryParameters, {
        'year': 2026,
        'month': 10,
        'monasterySpaceId': 4,
        'status': 2,
      });
      final body = {
        'monasterySpaceId': 4,
        'donationType': 1,
        'dayOfMonth': 31,
        'monthsCount': 3,
        'startDate': '2026-10-01T00:00:00.000Z',
        'pickupTimeOfDay': '00:30:00',
      };
      await repo.donate(body, recurring: true);
      await repo.donate(body, recurring: true, manual: true);
      expect(adapter.requests[1].path, '/api/v1/donations/recurring/request');
      expect(adapter.requests[2].path, '/api/v1/donations/recurring/manual');
      expect(adapter.requests[1].data, body);
    },
  );

  test(
    'review, deletion and notification use backend verb and field names',
    () async {
      final adapter = FakeAdapter((_) => ok(true));
      final repo = MobileRepository(service(adapter));
      await repo.donationAction(
        9,
        'review',
        body: {'status': 1, 'note': 'သာဓု'},
      );
      await repo.donationAction(9, 'delete');
      await repo.notification(12, 7);
      await repo.notification(12, 7, delete: true);
      expect(adapter.requests[0].method, 'POST');
      expect(adapter.requests[0].path, '/api/v1/donations/9/review');
      expect(adapter.requests[1].method, 'DELETE');
      expect(adapter.requests[1].path, '/api/v1/donations/9');
      expect(adapter.requests[2].method, 'PATCH');
      expect(adapter.requests[2].data, {'notificationId': 12, 'userId': 7});
      expect(adapter.requests[3].method, 'DELETE');
      expect(adapter.requests[3].data, {'notificationId': 12, 'userId': 7});
    },
  );

  test('HTTP 200 business failures remain failures', () async {
    final adapter = FakeAdapter(
      (_) => ResponseBody.fromString(
        '{"isSuccess":false,"message":"Completed donations cannot be deleted."}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
    await expectLater(
      MobileRepository(service(adapter)).donationAction(3, 'delete'),
      throwsA(
        isA<ApiFailure>().having(
          (e) => e.message,
          'message',
          contains('Completed'),
        ),
      ),
    );
  });

  test(
    'concurrent expired requests share a refresh and retry only once',
    () async {
      var refreshes = 0;
      final adapter = FakeAdapter((r) async {
        if (r.path.endsWith('/refresh-token')) {
          refreshes++;
          expect(r.data, {'userId': 7, 'refreshToken': 'old-refresh'});
          // Arrange & Act: yield microtask so concurrent requests queue behind one refresh
          await Future<void>.microtask(() {});
          return ok({
            ...session,
            'accessToken': 'new-access',
            'refreshToken': 'new-refresh',
          });
        }
        return r.headers['Authorization'] == 'Bearer new-access'
            ? ok(true)
            : fail(401, 'Expired');
      });
      final api = service(adapter)..setSession('old-access', 'old-refresh', 7);
      await Future.wait([
        api.get('/api/v1/user/7'),
        api.get('/api/v1/user/7/settings'),
      ]);
      expect(refreshes, 1);
      expect(
        adapter.requests.where((r) => r.path.endsWith('/refresh-token')),
        hasLength(1),
      );
    },
  );

  test(
    'refresh failure clears credentials and signals session expiry',
    () async {
      final adapter = FakeAdapter((_) => fail(401, 'Expired'));
      var expired = false;
      final api = service(adapter)
        ..setSession('old', 'refresh', 7)
        ..onSessionExpired = () => expired = true;
      await expectLater(api.get('/api/v1/user/7'), throwsA(isA<ApiFailure>()));
      expect(expired, isTrue);
      expect(adapter.requests, hasLength(2));
    },
  );

  test('recurring clock time keeps the selected Myanmar wall-clock time', () {
    // Arrange
    const time = TimeOfDay(hour: 6, minute: 0);

    // Act
    final value = recurringClockTime(time);

    // Assert
    expect(value, '06:00:00');
  });

  test(
    'Myanmar time helpers round-trip UTC instants and label the Myanmar date',
    () {
      // Arrange
      final utc = DateTime.utc(2026, 12, 23, 22, 30);

      // Act
      final myanmar = utcToMyanmar(utc);
      final roundTrip = myanmarToUtc(myanmar);
      final label = dateLabel(utc);

      // Assert
      expect(
        (
          myanmar.year,
          myanmar.month,
          myanmar.day,
          myanmar.hour,
          myanmar.minute,
        ),
        (2026, 12, 24, 5, 0),
      );
      expect(roundTrip, utc);
      expect(label, '၂၄ ဒီဇင်ဘာ ၂၀၂၆ • နံနက် ၅:၀၀');
    },
  );

  test(
    'Myanmar date labels format plain calendar dates without shifting days',
    () {
      // Arrange
      final first = DateTime(2026, 1, 1);
      final last = DateTime(2026, 1, 31);

      // Act & Assert
      expect(burmeseMonthYear(first), 'ဇန်နဝါရီ ၂၀၂၆');
      expect(burmeseDayMonth(first), '၁ ဇန်နဝါရီ');
      expect(burmeseDayMonth(last), '၃၁ ဇန်နဝါရီ');
    },
  );

  testWidgets(
    'Burmese auth renders at narrow mobile width and offers role selection',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('ဝင်ရောက်ရန်'), findsOneWidget);
      expect(find.text('အီးမေးလ် သို့မဟုတ် ဖုန်းနံပါတ်'), findsOneWidget);
      expect(find.textContaining('OTP'), findsNothing);
      await tester.tap(find.text('အကောင့်သစ်'));
      await tester.pumpAndSettle();
      expect(find.text('အလှူရှင်'), findsOneWidget);
      expect(find.text('ဆက်သွယ်ရန် ဖုန်းနံပါတ် (ရှိပါက)'), findsOneWidget);
      await tester.tap(find.text('သံဃာတော်'));
      await tester.pumpAndSettle();
      expect(find.text('ကျောင်းတိုက်အမည်'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('donor shell has five tabs and notification badge', (
    tester,
  ) async {
    final adapter = FakeAdapter((r) {
      if (r.path.endsWith('/calendar')) {
        return ok({'totalDonationsCount': 0, 'totalAmount': 0, 'days': []});
      }
      if (r.path.endsWith('/notification/feed')) {
        return ok(
          [
            {'id': 1, 'message': 'အသိပေးချက်', 'isRead': false},
          ],
          pagination: {
            'nextCursor': null,
            'hasNextPage': false,
            'pageSize': 50,
          },
        );
      }
      return ok([], pagination: pagination);
    });
    Get.put(service(adapter));
    final auth = Get.put(AuthController(AuthRepository(AuthProvider())));
    auth.currentUser.value = UserModel.fromJson({
      ...session,
      'name': 'အလှူရှင်',
    });
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byType(NotchedBottomNavItem), findsNWidgets(4));
    expect(find.byType(Badge), findsOneWidget);
    expect(find.text('ဆွမ်းပြက္ခဒိန်'), findsOneWidget);
    await tester.tap(find.text('လှူဒါန်းမှု'));
    await tester.pumpAndSettle();
    expect(find.text('မိမိ၏ လှူဒါန်းမှုများ'), findsOneWidget);
    expect(
      adapter.requests.any(
        (r) =>
            (r.path == '/api/v1/donations' ||
                r.path == '/api/v1/donations/feed') &&
            r.queryParameters['donorId'] == 7,
      ),
      isTrue,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('viewer does not get review schedule or delete actions', (
    tester,
  ) async {
    final adapter = FakeAdapter((_) => ok(true));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DonationCard(
            donation: const Donation(
              id: 4,
              monasteryId: 1,
              type: 1,
              status: 2,
              donorId: 7,
            ),
            repo: MobileRepository(service(adapter)),
            user: UserModel(
              id: '7',
              name: 'Donor',
              permissions: const ['Donation.Cancel', 'Donation.Review'],
            ),
            mine: const [Monastery(id: 1, name: 'Space', roleId: 4)],
            onChanged: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('အလှူကို ပယ်ဖျက်ရန်'), findsOneWidget);
    expect(find.text('လက်ခံရန် သို့မဟုတ် ငြင်းပယ်ရန်'), findsNothing);
    expect(find.text('ကြိုယူ/ပြန်ပို့ချိန် သတ်မှတ်ရန်'), findsNothing);
    expect(find.text('မှတ်တမ်းကို အပြီးဖယ်ရှားရန်'), findsNothing);
  });

  testWidgets('completed donations cannot be cancelled or deleted', (
    tester,
  ) async {
    final adapter = FakeAdapter((_) => ok(true));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DonationCard(
            donation: const Donation(
              id: 4,
              monasteryId: 1,
              type: 1,
              status: 3,
              donorId: 7,
            ),
            repo: MobileRepository(service(adapter)),
            user: UserModel(
              id: '7',
              name: 'Monk',
              roleId: 2,
              permissions: const [
                'Donation.Cancel',
                'Donation.Delete',
                'Donation.Schedule',
                'Donation.Review',
              ],
            ),
            mine: const [
              Monastery(id: 1, name: 'Space', roleId: 1, isOwner: true),
            ],
            onChanged: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('အသေးစိတ် ကြည့်ရန်'), findsOneWidget);
    expect(find.text('မှတ်တမ်းကို အပြီးဖယ်ရှားရန်'), findsNothing);
    expect(find.text('အလှူကို ပယ်ဖျက်ရန်'), findsNothing);
    expect(find.text('လက်ခံရန် သို့မဟုတ် ငြင်းပယ်ရန်'), findsNothing);
  });

  test(
    'session persistence: saves session to flutter_secure_storage and restores on startup',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const secureStorage = FlutterSecureStorage();
      Get.put<FlutterSecureStorage>(secureStorage);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      Get.put<SharedPreferences>(prefs);

      final api = service(FakeAdapter((_) => ok(true)));
      Get.put<ApiService>(api);
      final repo = AuthRepository(AuthProvider());
      final controller = AuthController(repo, secureStorage: secureStorage);
      Get.put<ThemeController>(ThemeController());
      Get.put<AuthController>(controller);

      expect(controller.isAuthenticated, isFalse);

      final testUser = UserModel(
        id: '42',
        name: 'Test Donor',
        roleId: 3,
        token: 'jwt-access-token',
        refreshToken: 'jwt-refresh-token',
        permissions: const ['Donation.Create'],
      );
      // Act
      controller.currentUser.value = testUser;
      await controller.flushStorage();

      final stored = await secureStorage.read(key: AuthController.sessionKey);
      // Assert
      expect(stored, isNotNull);
      final decoded = jsonDecode(stored!) as Map<String, dynamic>;
      expect(decoded['id'], 42);
      expect(decoded['name'], 'Test Donor');
      expect(decoded['accessToken'], 'jwt-access-token');
      expect(decoded['refreshToken'], 'jwt-refresh-token');

      // Reset Get and simulate fresh launch with secure storage
      Get.reset();
      Get.put<FlutterSecureStorage>(secureStorage);
      Get.put<SharedPreferences>(prefs);
      Get.put<ApiService>(service(FakeAdapter((_) => ok(true))));
      final newController = AuthController(
        repo,
        secureStorage: secureStorage,
        initialSession: stored,
      );
      Get.put<AuthController>(newController);

      expect(newController.isAuthenticated, isTrue);
      expect(newController.currentUser.value?.id, '42');
      expect(newController.currentUser.value?.name, 'Test Donor');
      expect(newController.currentUser.value?.token, 'jwt-access-token');

      // Act: refresh tokens
      Get.find<ApiService>().onTokenRefreshed?.call(
        'new-access-token',
        'new-refresh-token',
      );
      await newController.flushStorage();
      final updatedStored = await secureStorage.read(
        key: AuthController.sessionKey,
      );
      expect(updatedStored, isNotNull);
      final updatedDecoded = jsonDecode(updatedStored!) as Map<String, dynamic>;
      expect(updatedDecoded['accessToken'], 'new-access-token');
      expect(updatedDecoded['refreshToken'], 'new-refresh-token');

      // Act: clear session
      newController.currentUser.value = null;
      await newController.flushStorage();
      // Assert
      expect(await secureStorage.read(key: AuthController.sessionKey), isNull);
    },
  );

  test(
    'migration fallback: migrates legacy session from shared_preferences to flutter_secure_storage',
    () async {
      const legacyJson =
          '{"id": 99, "name": "Legacy User", "roleId": 3, "accessToken": "legacy-token", "refreshToken": "legacy-refresh"}';
      FlutterSecureStorage.setMockInitialValues({});
      const secureStorage = FlutterSecureStorage();
      Get.put<FlutterSecureStorage>(secureStorage);

      SharedPreferences.setMockInitialValues({
        AuthController.sessionKey: legacyJson,
      });
      final prefs = await SharedPreferences.getInstance();
      Get.put<SharedPreferences>(prefs);

      final api = service(FakeAdapter((_) => ok(true)));
      Get.put<ApiService>(api);
      final repo = AuthRepository(AuthProvider());
      final controller = AuthController(repo, secureStorage: secureStorage);
      Get.put<ThemeController>(ThemeController());
      Get.put<AuthController>(controller);

      // Act
      await controller.flushStorage();

      // Assert
      expect(controller.isAuthenticated, isTrue);
      expect(controller.currentUser.value?.id, '99');
      final migrated =
          jsonDecode(
                await secureStorage.read(key: AuthController.sessionKey) ??
                    '{}',
              )
              as Map<String, dynamic>;
      expect(migrated['id'], 99);
      expect(migrated['name'], 'Legacy User');
      expect(migrated['accessToken'], 'legacy-token');
      expect(migrated['refreshToken'], 'legacy-refresh');
      expect(prefs.getString(AuthController.sessionKey), isNull);
    },
  );

  testWidgets(
    'logout shows prompt dialog and confirming clears session from secure storage',
    (tester) async {
      const initialJson =
          '{"id": 42, "name": "Donor", "phoneNumber": "09123", "roleId": 3, "accessToken": "token", "refreshToken": "refresh"}';
      FlutterSecureStorage.setMockInitialValues({
        AuthController.sessionKey: initialJson,
      });
      const secureStorage = FlutterSecureStorage();
      Get.put<FlutterSecureStorage>(secureStorage);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      Get.put<SharedPreferences>(prefs);

      final api = service(FakeAdapter((_) => ok(true)));
      Get.put<ApiService>(api);
      final repo = AuthRepository(AuthProvider());
      final controller = AuthController(
        repo,
        secureStorage: secureStorage,
        initialSession: initialJson,
      );
      Get.put<ThemeController>(ThemeController());
      Get.put<AuthController>(controller);

      final appRouter = AppRouter(authController: controller);
      addTearDown(() {
        appRouter.dispose();
      });

      await tester.pumpWidget(
        GetMaterialApp.router(
          routeInformationProvider: appRouter.router.routeInformationProvider,
          routeInformationParser: appRouter.router.routeInformationParser,
          routerDelegate: appRouter.router.routerDelegate,
          backButtonDispatcher: appRouter.router.backButtonDispatcher,
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.isAuthenticated, isTrue);
      expect(
        await secureStorage.read(key: AuthController.sessionKey),
        isNotNull,
      );

      controller.logout();
      await tester.pumpAndSettle();

      expect(find.text('အကောင့်မှ ထွက်မည်'), findsOneWidget);
      expect(find.text('ထွက်မည်'), findsOneWidget);

      await tester.tap(find.text('ထွက်မည်'));
      await tester.pumpAndSettle();

      expect(controller.isAuthenticated, isFalse);
      expect(controller.currentUser.value, isNull);
      await tester.pump(const Duration(milliseconds: 10));
      expect(await secureStorage.read(key: AuthController.sessionKey), isNull);
    },
  );

  test('refresh-token request omits expired Authorization header', () async {
    var calls = 0;
    final adapter = FakeAdapter((r) {
      calls++;
      if (r.path == '/api/v1/auth/refresh-token') {
        expect(r.headers.containsKey('Authorization'), isFalse);
        return ok({'accessToken': 'new-access', 'refreshToken': 'new-refresh'});
      }
      if (calls == 1) {
        return fail(401, 'Unauthorized');
      }
      expect(r.headers['Authorization'], 'Bearer new-access');
      return ok({'id': 1});
    });
    final api = service(adapter);
    api.setSession('expired-access', 'refresh-1', 7);
    final res = await api.get('/api/v1/user/7');
    expect(res.data['data']['id'], 1);
  });

  testWidgets('logout fails when network is offline and keeps session intact', (
    tester,
  ) async {
    const initialJson =
        '{"id": 42, "name": "Donor", "phoneNumber": "09123", "roleId": 3, "accessToken": "token", "refreshToken": "refresh"}';
    FlutterSecureStorage.setMockInitialValues({
      AuthController.sessionKey: initialJson,
    });
    const secureStorage = FlutterSecureStorage();
    Get.put<FlutterSecureStorage>(secureStorage);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    Get.put<SharedPreferences>(prefs);

    // Simulates network failure / 500 error on /api/v1/auth/logout
    final api = service(
      FakeAdapter((r) {
        if (r.path.endsWith('/logout')) {
          return fail(500, 'Network disconnected');
        }
        return ok(true);
      }),
    );
    Get.put<ApiService>(api);
    final repo = AuthRepository(AuthProvider());
    final controller = AuthController(
      repo,
      secureStorage: secureStorage,
      initialSession: initialJson,
    );
    Get.put<ThemeController>(ThemeController());
    Get.put<AuthController>(controller);

    final appRouter = AppRouter(authController: controller);
    addTearDown(() {
      appRouter.dispose();
    });

    await tester.pumpWidget(
      GetMaterialApp.router(
        routeInformationProvider: appRouter.router.routeInformationProvider,
        routeInformationParser: appRouter.router.routeInformationParser,
        routerDelegate: appRouter.router.routerDelegate,
        backButtonDispatcher: appRouter.router.backButtonDispatcher,
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.isAuthenticated, isTrue);

    controller.logout();
    await tester.pumpAndSettle();

    expect(find.text('အကောင့်မှ ထွက်မည်'), findsOneWidget);
    expect(find.text('ထွက်မည်'), findsOneWidget);

    await tester.tap(find.text('ထွက်မည်'));
    await tester.pumpAndSettle();

    // Session remains intact because network/server failed
    expect(controller.isAuthenticated, isTrue);
    expect(controller.currentUser.value, isNotNull);
    expect(await secureStorage.read(key: AuthController.sessionKey), isNotNull);
  });

  testWidgets('LoadView renders ShimmerSkeletonList while loading', (
    tester,
  ) async {
    final completer = Completer<String>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoadView<String>(
            future: completer.future,
            retry: () {},
            builder: (data) => Text(data),
          ),
        ),
      ),
    );

    expect(find.byType(ShimmerSkeletonList), findsOneWidget);
    expect(find.byType(ShimmerSkeletonCard), findsWidgets);

    completer.complete('Loaded Content');
    await tester.pumpAndSettle();

    expect(find.byType(ShimmerSkeletonList), findsNothing);
    expect(find.text('Loaded Content'), findsOneWidget);
  });

  testWidgets(
    'EmptyStateView renders icon, title, description, and optional action',
    (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmptyStateView(
              icon: Icons.volunteer_activism_outlined,
              title: 'လှူဒါန်းမှု မှတ်တမ်း မရှိသေးပါ',
              description:
                  'ဆွမ်း သို့မဟုတ် ဝတ္ထုငွေ လှူဒါန်းမှုများကို ဤနေရာတွင် စာရင်းသွင်း ကြည့်ရှုနိုင်ပါသည်။',
              actionLabel: 'လှူဒါန်းရန်',
              onAction: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('လှူဒါန်းမှု မှတ်တမ်း မရှိသေးပါ'), findsOneWidget);
      expect(
        find.text(
          'ဆွမ်း သို့မဟုတ် ဝတ္ထုငွေ လှူဒါန်းမှုများကို ဤနေရာတွင် စာရင်းသွင်း ကြည့်ရှုနိုင်ပါသည်။',
        ),
        findsOneWidget,
      );
      expect(find.text('လှူဒါန်းရန်'), findsOneWidget);

      await tester.tap(find.text('လှူဒါန်းရန်'));
      expect(tapped, isTrue);
    },
  );
}
