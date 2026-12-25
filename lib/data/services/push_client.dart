import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// The only place that talks to Firebase, so the rest of the app can be tested
/// without it.
class PushClient {
  /// Throws when the build has no `google-services.json`.
  Future<void> start() => Firebase.initializeApp();

  Future<void> requestPermission() =>
      FirebaseMessaging.instance.requestPermission();

  // The server sends to registration tokens, not to the newer installation IDs.
  // Move both sides together before replacing these three calls.
  // ignore: deprecated_member_use
  Future<String?> getToken() => FirebaseMessaging.instance.getToken();

  // ignore: deprecated_member_use
  Future<void> deleteToken() => FirebaseMessaging.instance.deleteToken();

  Stream<String> get tokenChanges =>
      // ignore: deprecated_member_use
      FirebaseMessaging.instance.onTokenRefresh;

  /// Text of each message that arrives while the app is on screen.
  Stream<String?> get messages =>
      FirebaseMessaging.onMessage.map((message) => message.notification?.body);

  /// Pop-ups tapped while the app was in the background.
  Stream<void> get taps => FirebaseMessaging.onMessageOpenedApp;

  /// Whether tapping a pop-up started the app.
  Future<bool> launchedByTap() async =>
      await FirebaseMessaging.instance.getInitialMessage() != null;
}
