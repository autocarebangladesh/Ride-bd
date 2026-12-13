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
  static String? _registeredUserId;
  static String? _registeredToken;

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

    _tokenSubscription ??= messaging.onTokenRefresh.listen((newToken) async {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null &&
          _registeredUserId == user.id &&
          _registeredToken != null &&
          _registeredToken != newToken) {
        try {
          await Supabase.instance.client.from('rbd_device_tokens')
              .delete()
              .eq('user_id', user.id)
              .eq('device_token', _registeredToken!);
        } catch (_) {
          // Register the new token even if cleanup of the old token fails.
        }
      }
      await _registerCurrentToken(tokenOverride: newToken);
    });

    _authSubscription ??= Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      _registerCurrentToken();
    });
  }

  /// Remove this installation's token before signing out so the previous
  /// account cannot continue receiving private ride notifications on this phone.
  static Future<void> signOut() async {
    await unregisterCurrentToken();
    await Supabase.instance.client.auth.signOut();
  }

  static Future<void> unregisterCurrentToken() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final token = _registeredUserId == user.id
          ? _registeredToken
          : await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await Supabase.instance.client.from('rbd_device_tokens')
            .delete()
            .eq('user_id', user.id)
            .eq('device_token', token);
      }
    } catch (_) {
      // Sign-out must remain possible even if token cleanup is temporarily unavailable.
    } finally {
      _registeredUserId = null;
      _registeredToken = null;
    }
  }

  static Future<void> _registerCurrentToken({String? tokenOverride}) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final token = tokenOverride ?? await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;

      if (_registeredUserId == user.id &&
          _registeredToken != null &&
          _registeredToken != token) {
        try {
          await Supabase.instance.client.from('rbd_device_tokens')
              .delete()
              .eq('user_id', user.id)
              .eq('device_token', _registeredToken!);
        } catch (_) {}
      }

      await Supabase.instance.client.from('rbd_device_tokens').upsert({
        'user_id': user.id,
        'device_token': token,
        'platform': 'android',
        'is_active': true,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,device_token');

      _registeredUserId = user.id;
      _registeredToken = token;
    } catch (_) {
      // Push registration must never prevent the ride app from opening.
    }
  }
}
