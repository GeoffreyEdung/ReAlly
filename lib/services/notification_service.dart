import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  Future<void> initialize() async {
    NotificationSettings settings = await _messaging.getNotificationSettings();

    if (settings.authorizationStatus == AuthorizationStatus.notDetermined) {
      final updatedSettings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      
      // If permission is denied or fails silently due to missing Xcode capabilities, warn the user.
      if (updatedSettings.authorizationStatus == AuthorizationStatus.denied) {
        EasyLoading.showInfo(
          "Push notifications are currently disabled. Please enable them in your device settings to receive job alerts.",
          duration: const Duration(seconds: 8),
          dismissOnTap: true,
        );
      }
    } else if (settings.authorizationStatus == AuthorizationStatus.denied) {
      // If already denied from a previous launch, gently remind them occasionally or silently ignore.
      // We will show a brief toast to remind them.
      EasyLoading.showInfo(
        "Notifications are disabled. Enable in Settings for job alerts.",
        duration: const Duration(seconds: 4),
      );
    }

    // Save the initial token
    await _saveTokenToFirestore();

    // Refresh the token whenever it changes (e.g., device restore, new install)
    _messaging.onTokenRefresh.listen((newToken) {
      _saveTokenToFirestoreWithValue(newToken);
    });

    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);
  }

  /// Save the current FCM token to the signed-in user's Firestore document.
  Future<void> _saveTokenToFirestore() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await _saveTokenToFirestoreWithValue(token);
      }
    } catch (_) {}
  }

  Future<void> _saveTokenToFirestoreWithValue(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'fcmToken': token,
    });
  }

  void _handleForegroundMessage(RemoteMessage message) {
    if (message.notification != null) {
      EasyLoading.showInfo(
          "${message.notification!.title}: ${message.notification!.body}");
    }
  }

  void _handleBackgroundMessage(RemoteMessage message) {
    // Background messages are handled by the OS
  }

  Future<void> subscribeToTopic(String topic) async {
    await _messaging.subscribeToTopic(topic);
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    await _messaging.unsubscribeFromTopic(topic);
  }

  Future<String?> getToken() async {
    return await _messaging.getToken();
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

