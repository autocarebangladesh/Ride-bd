import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/app.dart';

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
    anonKey: supabaseAnonKey,
  );

  runApp(const RideBdApp());
}
