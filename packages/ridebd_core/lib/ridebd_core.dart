import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RideBdCore {
  static Future<void> initialize() async {
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_ANON_KEY');
    if (url.isEmpty || key.isEmpty) {
      throw StateError('SUPABASE_URL and SUPABASE_ANON_KEY must be supplied with --dart-define.');
    }
    await Supabase.initialize(url: url, anonKey: key);
  }
  static SupabaseClient get db => Supabase.instance.client;
  static ThemeData theme({Color accent = const Color(0xFF6D4AFF)}) => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.light),
    scaffoldBackgroundColor: const Color(0xFFF6F7FC),
    appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF6F7FC), elevation: 0, centerTitle: false),
    cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE8EAF3))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: accent, width: 1.5)),
    ),
  );
}

class RideBdHeader extends StatelessWidget {
  const RideBdHeader({super.key, required this.title, required this.subtitle, this.icon = Icons.route_rounded});
  final String title, subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 48, height: 48, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF7454FF), Color(0xFF2785F7)]), borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: Colors.white)),
    const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Color(0xFF171A2B))),
      Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF7A8096))),
    ])),
  ]);
}

class RideBdMetric extends StatelessWidget {
  const RideBdMetric({super.key, required this.label, required this.value, required this.icon, this.tint = const Color(0xFF6D4AFF)});
  final String label, value;
  final IconData icon;
  final Color tint;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Icon(icon, color: tint), const SizedBox(height: 12),
    Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
    Text(label, style: const TextStyle(color: Color(0xFF7A8096), fontSize: 12)),
  ])));
}
