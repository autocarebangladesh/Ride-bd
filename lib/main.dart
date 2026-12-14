import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'src/app.dart';
import 'src/firebase_push_service.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const expectedSupabaseHost = 'xjcinxqubjpgbncwalrc.supabase.co';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final parsedUrl = Uri.tryParse(supabaseUrl);
  final validProjectUrl = parsedUrl != null &&
      parsedUrl.scheme == 'https' &&
      parsedUrl.host == expectedSupabaseHost &&
      (parsedUrl.path.isEmpty || parsedUrl.path == '/') &&
      !parsedUrl.hasQuery &&
      !parsedUrl.hasFragment;

  if (!validProjectUrl || supabaseAnonKey.isEmpty) {
    runApp(const RideBdApp(configurationMissing: true));
    return;
  }

  await Supabase.initialize(
    url: 'https://$expectedSupabaseHost',
    publishableKey: supabaseAnonKey,
  );

  if (['customer', 'driver'].contains(
      const String.fromEnvironment('RIDE_BD_APP_ROLE', defaultValue: 'customer'))) {
    try { await MobileAds.instance.initialize(); } catch (_) {}
  }

  try {
    await Firebase.initializeApp();
    await RideBdPushService.initialize();
  } catch (_) {
    // Firebase setup must not block core Ride BD booking/login.
  }

  runApp(const RideBdApp());
}
