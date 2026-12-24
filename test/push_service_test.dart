import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hsum_chaint/core/bindings/initial_bindings.dart';
import 'package:hsum_chaint/core/theme/theme_controller.dart';
import 'package:hsum_chaint/data/models/user_model.dart';
import 'package:hsum_chaint/data/providers/auth_provider.dart';
import 'package:hsum_chaint/data/repositories/auth_repository.dart';
import 'package:hsum_chaint/data/repositories/mobile_repository.dart';
import 'package:hsum_chaint/data/services/api_service.dart';
import 'package:hsum_chaint/data/services/push_client.dart';
import 'package:hsum_chaint/features/authentication/controllers/auth_controller.dart';
import 'package:hsum_chaint/features/home/screens/home_screen.dart';
import 'package:hsum_chaint/features/mobile/notifications_screen.dart';
import 'package:hsum_chaint/features/mobile/push_service.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'widget_test.dart' show FakeAdapter, ok, service, session;

class FakePushClient implements PushClient {
  final calls = <String>[];
  final tokens = StreamController<String>.broadcast(sync: true);
  final incoming = StreamController<String?>.broadcast(sync: true);
  final tapped = StreamController<void>.broadcast(sync: true);
  bool failStart = false;
  bool launched = false;
  Completer<void>? permission;

  @override
  Future<void> start() async {
    if (failStart) throw StateError('no google-services.json');
    calls.add('start');
  }

  @override
  Future<void> requestPermission() async {
    calls.add('permission');
    await permission?.future;
  }

  @override
  Future<String?> getToken() async {
    calls.add('getToken');
    return 'phone-token';
  }

  @override
  Future<void> deleteToken() async => calls.add('deleteToken');

  @override
  Stream<String> get tokenChanges => tokens.stream;
  @override
  Stream<String?> get messages => incoming.stream;
  @override
  Stream<void> get taps => tapped.stream;
  @override
  Future<bool> launchedByTap() async => launched;
}

UserModel user(int id, {String accessToken = 'access'}) =>
    UserModel.fromJson({...session, 'id': id, 'accessToken': accessToken});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakePushClient client;
  late Rxn<UserModel> currentUser;
  late List<(int, String)> saved;

  setUpAll(() => initializeDateFormatting('my'));
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    client = FakePushClient();
    currentUser = Rxn<UserModel>();
    saved = [];
  });
  tearDown(Get.reset);

  Future<PushService> startService() async {
    final push = Get.put(
      PushService(
        currentUser: currentUser,
        saveToken: (id, token) async => saved.add((id, token)),
        client: client,
        prefs: await SharedPreferences.getInstance(),
      ),
    );
    await push.idle;
    return push;
  }

  test('does nothing until someone signs in, then saves the token', () async {
    // Arrange
    final push = await startService();
    expect(client.calls, isEmpty);

    // Act
    currentUser.value = user(7);
    await push.idle;

    // Assert
    expect(client.calls, ['start', 'permission', 'getToken']);
    expect(saved, [(7, 'phone-token')]);
  });

  test('saves the token for a restored session and asks only once', () async {
    // Arrange
    SharedPreferences.setMockInitialValues({
      PushService.permissionAskedKey: true,
    });
    currentUser.value = user(7);

    // Act
    await startService();

    // Assert
    expect(client.calls, ['start', 'getToken']);
    expect(saved, [(7, 'phone-token')]);
  });

  test('sends a changed token, but ignores renewed session tokens', () async {
    // Arrange
    currentUser.value = user(7);
    final push = await startService();

    // Act
    currentUser.value = user(7, accessToken: 'renewed');
    client.tokens.add('new-token');
    await push.idle;

    // Assert
    expect(saved, [(7, 'phone-token'), (7, 'new-token')]);
    expect(client.calls.where((call) => call == 'getToken'), hasLength(1));
  });

  test('deletes the token on sign-out before linking the next user', () async {
    // Arrange
    currentUser.value = user(7);
    final push = await startService();
    client.calls.clear();

    // Act
    currentUser.value = null;
    currentUser.value = user(8);
    await push.idle;

    // Assert
    expect(client.calls, ['deleteToken', 'getToken']);
    expect(saved.last, (8, 'phone-token'));
  });

  test('does not save a token once the user has signed out', () async {
    // Arrange
    client.permission = Completer<void>();
    final push = await startService();
    currentUser.value = user(7);
    await pumpEventQueue();

    // Act
    currentUser.value = null;
    client.permission!.complete();
    await push.idle;

    // Assert
    expect(saved, isEmpty);
    expect(client.calls.last, 'deleteToken');
  });

  test('an expired session deletes the token', () async {
    // Arrange
    final api = service(FakeAdapter((_) => ok(null)));
    Get.put<ApiService>(api);
    final auth = Get.put(AuthController(AuthRepository(AuthProvider())));
    currentUser = auth.currentUser..value = user(7);
    final push = await startService();

    // Act
    api.onSessionExpired!();
    await push.idle;

    // Assert
    expect(client.calls.last, 'deleteToken');
  });

  test('a push failure leaves the user signed in', () async {
    // Arrange
    client.failStart = true;
    final push = await startService();

    // Act
    currentUser.value = user(7);
    await push.idle;

    // Assert
    expect(currentUser.value?.id, '7');
    expect(saved, isEmpty);
  });

  test('is set up on Android only', () async {
    // Arrange
    Get.put(await SharedPreferences.getInstance());
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    // Act
    InitialBindings().dependencies();

    // Assert
    expect(PushService.isSupported, isFalse);
    expect(Get.isRegistered<PushService>(), isFalse);
  });

  test('repository sends the token to the signed-in user route', () async {
    // Arrange
    final adapter = FakeAdapter((_) => ok(null));

    // Act
    await MobileRepository(service(adapter)).savePushToken(7, 'phone-token');

    // Assert
    expect(adapter.requests.single.method, 'PUT');
    expect(adapter.requests.single.path, '/api/v1/user/7/push-token');
    expect(adapter.requests.single.data, {'token': 'phone-token'});
  });

  group('home screen', () {
    late int unread;

    Future<void> pumpHome(WidgetTester tester) async {
      unread = 0;
      SharedPreferences.setMockInitialValues({
        PushService.permissionAskedKey: true,
      });
      Get.put<ApiService>(
        service(
          FakeAdapter((request) {
            if (request.path.endsWith('/notification/feed')) {
              return ok([
                for (var id = unread; id > 0; id--)
                  {'id': id, 'message': 'message $id', 'isRead': false},
              ]);
            }
            if (request.path.endsWith('/upcoming')) return ok(null);
            return ok({'items': [], 'days': [], 'monasteryBreakdown': []});
          }),
        ),
      );
      Get.put(ThemeController());
      final auth = Get.put(AuthController(AuthRepository(AuthProvider())));
      currentUser = auth.currentUser..value = user(7);
      await startService();
      await tester.pumpWidget(
        const MaterialApp(home: HomeScreen(tab: 'donations')),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('an arriving message updates the bell and shows its text', (
      tester,
    ) async {
      // Arrange
      await pumpHome(tester);
      expect(find.text('၁'), findsNothing);

      // Act
      unread = 1;
      client.incoming.add('အလှူအသစ် ရောက်ရှိပါသည်။');
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('၁'), findsOneWidget);
      expect(find.text('အလှူအသစ် ရောက်ရှိပါသည်။'), findsOneWidget);
    });

    testWidgets('a tap opens the list once and refreshes it if already open', (
      tester,
    ) async {
      // Arrange
      await pumpHome(tester);
      unread = 1;

      // Act
      client.tapped.add(null);
      await tester.pumpAndSettle();
      expect(find.text('message ၁'), findsOneWidget);
      unread = 2;
      client.tapped.add(null);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(NotificationsScreen), findsOneWidget);
      expect(find.text('message ၂'), findsOneWidget);
    });

    testWidgets('a tap that launched the app opens the list', (tester) async {
      // Arrange
      client.launched = true;

      // Act
      await pumpHome(tester);

      // Assert
      expect(find.byType(NotificationsScreen), findsOneWidget);
    });
  });
}
