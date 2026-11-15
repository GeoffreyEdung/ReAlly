import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

final FlutterLocalNotificationsPlugin _localNotifications =
    FlutterLocalNotificationsPlugin();

/// Must be a top-level function — called when message arrives while app is in background/killed.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  Future<void> initialize() async {
    // --- 1. Local notification plugin setup (for foreground banners on iOS) ---
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings =
        InitializationSettings(android: androidInit, iOS: iosInit);
    await _localNotifications.initialize(initSettings);

    // --- 2. Create Android high-importance channel ---
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'really_channel',
      'ReAlly Notifications',
      description: 'Job alerts and messages from ReAlly.',
      importance: Importance.max,
      playSound: true,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // --- 3. Request permission from iOS ---
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      EasyLoading.showInfo(
        "Notifications are disabled. Enable in Settings for job alerts.",
        duration: const Duration(seconds: 4),
      );
    }

    // --- 4. Show foreground notifications as banners ---
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // --- 5. Save device token ---
    await _saveTokenToFirestore();

    _messaging.onTokenRefresh.listen(_saveTokenToFirestoreWithValue);

    // --- 6. Foreground: show local notification banner ---
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification == null) return;

      _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'really_channel',
            'ReAlly Notifications',
            channelDescription: 'Job alerts and messages from ReAlly.',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
    });

    // --- 7. Tapped while app was in background ---
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // --- 8. Tapped from killed state ---
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }

    // --- 9. Auto-sync token and topics on auth state changes ---
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        await _saveTokenToFirestore();
      }
    });
  }

  void _handleNotificationTap(RemoteMessage message) {
    // Navigation can be added here in the future. For now, we ensure
    // the app opens; firebase_messaging handles routing to the foreground.
    // Example: if message.data['type'] == 'chat', navigate to chat screen.
  }

  Future<void> _saveTokenToFirestore() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) await _saveTokenToFirestoreWithValue(token);
    } catch (_) {}
  }

  Future<void> _saveTokenToFirestoreWithValue(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'fcmToken': token,
      }, SetOptions(merge: true));

      // Auto-subscribe Wranglers to dispatch broadcast topic
      final userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        final role = data?['userType'] ?? data?['role'];
        if (role == 'signWrangler') {
          await _messaging.subscribeToTopic('all_wranglers');
        }
      }
    } catch (_) {}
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
