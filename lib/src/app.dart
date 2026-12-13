import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RideBdApp extends StatelessWidget {
  const RideBdApp({super.key, this.configurationMissing = false});

  final bool configurationMissing;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ride BD',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087F5B)),
        useMaterial3: true,
      ),
      home: configurationMissing
          ? const _ConfigurationScreen()
          : const _SessionRouter(),
    );
  }
}

class _ConfigurationScreen extends StatelessWidget {
  const _ConfigurationScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Ride BD সেটআপ বাকি। README_BN.md অনুসরণ করে '
            'SUPABASE_URL এবং SUPABASE_ANON_KEY দিন।',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class _SessionRouter extends StatelessWidget {
  const _SessionRouter();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        if (session == null) return const _LoginScreen();
        return const _SignedInScreen();
      },
    );
  }
}

class _LoginScreen extends StatefulWidget {
  const _LoginScreen();

  @override
  State<_LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<_LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool isLoading = false;
  bool createAccount = false;
  String message = '';

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      isLoading = true;
      message = '';
    });

    try {
      final auth = Supabase.instance.client.auth;
      if (createAccount) {
        await auth.signUp(
          email: email.text.trim(),
          password: password.text,
        );
        if (mounted) {
          setState(() => message =
              'রেজিস্ট্রেশন অনুরোধ পাঠানো হয়েছে। ইমেইল ভেরিফিকেশন চাইলে সম্পন্ন করুন।');
        }
      } else {
        await auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => message = e.message);
    } catch (e) {
      if (mounted) setState(() => message = 'সমস্যা হয়েছে: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ride BD')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.two_wheeler, size: 64),
          const SizedBox(height: 12),
          Text(
            createAccount ? 'নতুন অ্যাকাউন্ট তৈরি করুন' : 'লগইন করুন',
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'ইমেইল',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: password,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'পাসওয়ার্ড',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: isLoading ? null : submit,
            child: Text(isLoading
                ? 'অপেক্ষা করুন...'
                : createAccount ? 'রেজিস্ট্রেশন' : 'লগইন'),
          ),
          TextButton(
            onPressed: isLoading
                ? null
                : () => setState(() {
                      createAccount = !createAccount;
                      message = '';
                    }),
            child: Text(createAccount
                ? 'আগে অ্যাকাউন্ট আছে? লগইন'
                : 'নতুন অ্যাকাউন্ট তৈরি করুন'),
          ),
          if (message.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(message, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}

class _SignedInScreen extends StatelessWidget {
  const _SignedInScreen();

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride BD'),
        actions: [
          IconButton(
            tooltip: 'লগআউট',
            onPressed: () => Supabase.instance.client.auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_outline, size: 56),
              const SizedBox(height: 12),
              const Text(
                'লগইন সফল হয়েছে',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(user?.email ?? ''),
              const SizedBox(height: 16),
              const Text(
                'পরবর্তী সংযোগে Customer/Rider role, বুকিং, GPS এবং '
                'Admin অনুমতি যুক্ত করতে হবে। এই স্ক্রিন এখনো পূর্ণ Dashboard নয়।',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
