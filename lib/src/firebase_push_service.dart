import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@pragma('vm:entry-point')
Future<void> rideBdFirebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class RideBdPushService {
  RideBdPushService._();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'ride_bd_notifications',
    'Ride BD Ride Alerts',
    description: 'নতুন রাইড, রাইড গ্রহণ ও যাত্রার জরুরি আপডেট',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static StreamSubscription<AuthState>? _authSubscription;
  static StreamSubscription<String>? _tokenSubscription;
  static StreamSubscription<RemoteMessage>? _foregroundSubscription;

  static Future<void> initialize() async {
    FirebaseMessaging.onBackgroundMessage(rideBdFirebaseBackgroundHandler);

    await _localNotifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    await _registerCurrentToken();

    _foregroundSubscription ??= FirebaseMessaging.onMessage.listen((message) async {
      final notification = message.notification;
      if (notification == null) return;
      await _localNotifications.show(
        message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
        notification.title ?? 'Ride BD',
        notification.body ?? 'নতুন রাইড আপডেট এসেছে',
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            ticker: 'Ride BD',
          ),
        ),
      );
    });

    _tokenSubscription ??= messaging.onTokenRefresh.listen((_) {
      _registerCurrentToken();
    });
    _authSubscription ??= Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      _registerCurrentToken();
    });
  }

  static Future<void> _registerCurrentToken() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;

      await Supabase.instance.client.from('rbd_device_tokens').upsert({
        'user_id': user.id,
        'device_token': token,
        'platform': 'android',
        'is_active': true,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,device_token');
    } catch (_) {
      // Push registration must never prevent the ride app from opening.
    }
  }
}
