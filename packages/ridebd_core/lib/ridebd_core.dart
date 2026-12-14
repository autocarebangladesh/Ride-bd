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

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RideBdAuthGate extends StatelessWidget {
  const RideBdAuthGate({super.key, required this.requiredRole, required this.child});
  final String requiredRole;
  final Widget child;
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: Supabase.instance.client.auth.onAuthStateChange,
    builder: (context, snapshot) {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return _RideBdLogin(requiredRole: requiredRole);
      return FutureBuilder(
        future: Supabase.instance.client.from('rbd_profiles').select('role').eq('id', user.id).maybeSingle(),
        builder: (context, profile) {
          if (profile.connectionState != ConnectionState.done) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          if (profile.hasError || profile.data?['role'] != requiredRole) {
            return Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.lock_outline, size: 42), const SizedBox(height: 12),
              Text('এই অ্যাপ ব্যবহারের অনুমতি নেই। প্রয়োজনীয় অ্যাকাউন্ট: $requiredRole', textAlign: TextAlign.center),
              const SizedBox(height: 12), FilledButton(onPressed: () => Supabase.instance.client.auth.signOut(), child: const Text('লগআউট')),
            ]))));
          }
          return child;
        },
      );
    },
  );
}
class _RideBdLogin extends StatefulWidget {
  const _RideBdLogin({required this.requiredRole});
  final String requiredRole;
  @override State<_RideBdLogin> createState() => _RideBdLoginState();
}
class _RideBdLoginState extends State<_RideBdLogin> {
  final email = TextEditingController(), password = TextEditingController(), name = TextEditingController(), phone = TextEditingController();
  bool register = false, busy = false;
  String error = '';
  @override void dispose() { email.dispose(); password.dispose(); name.dispose(); phone.dispose(); super.dispose(); }
  Future<void> submit() async {
    setState(() { busy = true; error = ''; });
    try {
      final auth = Supabase.instance.client.auth;
      if (register) {
        if (widget.requiredRole != 'customer') throw Exception('এই অ্যাপে নতুন অ্যাকাউন্ট খোলা যাবে না।');
        await auth.signUp(email: email.text.trim(), password: password.text, data: {'full_name': name.text.trim(), 'phone': phone.text.trim()});
      } else {
        await auth.signInWithPassword(email: email.text.trim(), password: password.text);
      }
    } catch (e) { setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Card(child: Padding(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const Icon(Icons.route_rounded, size: 48, color: Color(0xFF6D4AFF)),
    const SizedBox(height: 12), const Text('Ride BD', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
    Text(widget.requiredRole == 'customer' ? 'সম্মানিত যাত্রী' : widget.requiredRole == 'rider' ? 'সম্মানিত ড্রাইভার' : 'Admin Portal', textAlign: TextAlign.center),
    const SizedBox(height: 24),
    if (register) ...[
      TextField(controller: name, decoration: const InputDecoration(labelText: 'পূর্ণ নাম')),
      const SizedBox(height: 10), TextField(controller: phone, decoration: const InputDecoration(labelText: 'মোবাইল নম্বর')),
      const SizedBox(height: 10),
    ],
    TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'ইমেইল')),
    const SizedBox(height: 10), TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'পাসওয়ার্ড')),
    if (error.isNotEmpty) Padding(padding: const EdgeInsets.all(10), child: Text(error, style: const TextStyle(color: Colors.red))),
    const SizedBox(height: 14), FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'অপেক্ষা করুন...' : register ? 'অ্যাকাউন্ট তৈরি করুন' : 'লগইন')),
    if (widget.requiredRole == 'customer') TextButton(onPressed: busy ? null : () => setState(() { register = !register; error = ''; }), child: Text(register ? 'আগে থেকেই অ্যাকাউন্ট আছে? লগইন' : 'নতুন যাত্রী? অ্যাকাউন্ট তৈরি করুন')),
  ])))))));
}
