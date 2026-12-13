import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@pragma('vm:entry-point')
Future<void> rideBdFirebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class RideBdPushService {
  RideBdPushService._();

  static StreamSubscription<AuthState>? _authSubscription;
  static StreamSubscription<String>? _tokenSubscription;

  static Future<void> initialize() async {
    FirebaseMessaging.onBackgroundMessage(rideBdFirebaseBackgroundHandler);

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);
    await _registerCurrentToken();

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
