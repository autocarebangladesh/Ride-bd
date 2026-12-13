import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'role_aware_home.dart';

class RideBdApp extends StatelessWidget {
  const RideBdApp({super.key, this.configurationMissing = false});
  final bool configurationMissing;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Ride BD',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087F5B)),
      useMaterial3: true,
    ),
    home: configurationMissing ? const _ConfigurationScreen() : const _SessionRouter(),
  );
}

class _ConfigurationScreen extends StatelessWidget {
  const _ConfigurationScreen();
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(child: Padding(
      padding: EdgeInsets.all(24),
      child: Text('Ride BD সেটআপ বাকি। README_BN.md অনুসরণ করে SUPABASE_URL এবং SUPABASE_ANON_KEY দিন।', textAlign: TextAlign.center),
    )),
  );
}

class _SessionRouter extends StatelessWidget {
  const _SessionRouter();
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: Supabase.instance.client.auth.onAuthStateChange,
    builder: (context, snapshot) {
      if (Supabase.instance.client.auth.currentSession == null) return const _LoginScreen();
      return const RoleAwareHomeScreen();
    },
  );
}

class _LoginScreen extends StatefulWidget {
  const _LoginScreen({super.key});
  @override
  State<_LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<_LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  bool signup = false;
  String message = '';

  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }

  Future<void> submit() async {
    setState(() { loading = true; message = ''; });
    try {
      final auth = Supabase.instance.client.auth;
      if (signup) {
        await auth.signUp(email: email.text.trim(), password: password.text);
        if (mounted) setState(() => message = 'রেজিস্ট্রেশন অনুরোধ পাঠানো হয়েছে। ইমেইল ভেরিফিকেশন প্রয়োজন হলে সম্পন্ন করুন।');
      } else {
        await auth.signInWithPassword(email: email.text.trim(), password: password.text);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => message = e.message);
    } catch (e) {
      if (mounted) setState(() => message = 'সমস্যা হয়েছে: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ride BD')),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.two_wheeler, size: 64),
      Text(signup ? 'নতুন অ্যাকাউন্ট' : 'লগইন', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 20),
      TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'ইমেইল', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'পাসওয়ার্ড', border: OutlineInputBorder())),
      const SizedBox(height: 16),
      FilledButton(onPressed: loading ? null : submit, child: Text(loading ? 'অপেক্ষা করুন...' : signup ? 'রেজিস্ট্রেশন' : 'লগইন')),
      TextButton(onPressed: loading ? null : () => setState(() { signup = !signup; message = ''; }), child: Text(signup ? 'আগে অ্যাকাউন্ট আছে? লগইন' : 'নতুন অ্যাকাউন্ট তৈরি করুন')),
      if (message.isNotEmpty) Text(message, textAlign: TextAlign.center),
    ]),
  );
}
