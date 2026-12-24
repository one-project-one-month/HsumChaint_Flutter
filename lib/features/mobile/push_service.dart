import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/user_model.dart';
import '../../data/services/push_client.dart';

/// Links this phone to the signed-in user so notifications reach it as pop-ups.
///
/// A push problem is logged and never blocks signing in or out.
class PushService extends GetxService {
  PushService({
    required this.currentUser,
    required this.saveToken,
    required this.client,
    required this.prefs,
  });

  static const permissionAskedKey = 'push_permission_asked';

  /// Pop-ups are Android only for now; iPhone needs an Apple push key.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  final Rxn<UserModel> currentUser;
  final Future<void> Function(int userId, String token) saveToken;
  final PushClient client;
  final SharedPreferences prefs;

  /// True from the moment a pop-up is tapped until the home screen handles it.
  final RxBool openRequested = false.obs;

  final _messages = StreamController<String?>.broadcast();

  /// Text of each notification that arrives while the app is on screen.
  Stream<String?> get messages => _messages.stream;

  final _subscriptions = <StreamSubscription<void>>[];
  late final Worker _userWorker;
  int? _userId;
  bool _started = false;
  Future<void> _queue = Future.value();

  @visibleForTesting
  Future<void> get idle => _queue;

  @override
  void onInit() {
    super.onInit();
    _userWorker = ever(currentUser, _onUserChanged);
    _onUserChanged(currentUser.value);
  }

  @override
  void onClose() {
    _userWorker.dispose();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _messages.close();
    super.onClose();
  }

  void _onUserChanged(UserModel? user) {
    final userId = int.tryParse(user?.id ?? '');
    // The user also changes when the session tokens are renewed.
    if (userId == _userId) return;
    _userId = userId;
    _enqueue(userId == null ? _unlinkPhone : _linkPhone);
  }

  /// Runs one step at a time, so a quick sign-out and sign-in cannot overlap.
  void _enqueue(Future<void> Function() step) {
    _queue = _queue.then((_) async {
      try {
        await step();
      } catch (error) {
        // shortcut: a failed step is not retried until the next app start or
        // sign-in; add a retry if phones often miss pop-ups.
        debugPrint('Push setup failed: ${error.runtimeType}');
      }
    });
  }

  Future<void> _linkPhone() async {
    await _start();
    if (prefs.getBool(permissionAskedKey) != true) {
      await client.requestPermission();
      await prefs.setBool(permissionAskedKey, true);
    }
    // Saved even when permission is refused: the bell still updates, and
    // pop-ups work if the user allows them later in the phone's settings.
    await _save(await client.getToken());
  }

  Future<void> _unlinkPhone() async {
    if (_started) await client.deleteToken();
  }

  Future<void> _save(String? token) async {
    final userId = _userId;
    if (token != null && userId != null) await saveToken(userId, token);
  }

  Future<void> _start() async {
    if (_started) return;
    await client.start();
    _started = true;
    _subscriptions.addAll([
      client.tokenChanges.listen((token) => _enqueue(() => _save(token))),
      client.messages.listen(_messages.add),
      client.taps.listen((_) => openRequested.value = true),
    ]);
    if (await client.launchedByTap()) openRequested.value = true;
  }
}
