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
      child: Text('Ride BD সেটআপ বাকি। SUPABASE_URL এবং SUPABASE_ANON_KEY সেট করতে হবে।', textAlign: TextAlign.center),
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
  final name = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  bool signup = false;
  bool hidePassword = true;
  String message = '';
  bool success = false;
  bool verificationPending = false;

  @override
  void dispose() {
    name.dispose(); phone.dispose(); email.dispose(); password.dispose();
    super.dispose();
  }

  String friendlyAuthError(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('already registered') || m.contains('already been registered') || m.contains('user already exists')) {
      return 'এই ইমেইল দিয়ে আগে অ্যাকাউন্ট খোলা হয়েছে। লগইন করুন।';
    }
    if (m.contains('invalid login credentials')) return 'ইমেইল অথবা পাসওয়ার্ড ভুল। আবার লিখুন, অথবা নতুন অ্যাকাউন্ট খুলুন।';
    if (m.contains('invalid email')) return 'ইমেইল ঠিকানাটি সঠিক নয়। উদাহরণ: name@gmail.com';
    if (m.contains('password') && (m.contains('least') || m.contains('short') || m.contains('weak'))) return 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের দিন।';
    if (m.contains('email not confirmed')) return 'আপনার ইমেইল এখনো ভেরিফাই হয়নি। ইমেইলের Inbox/Spam-এ Ride BD-এর লিংক দেখুন।';
    if (m.contains('rate limit') || m.contains('too many')) return 'অনেকবার চেষ্টা হয়েছে। কিছুক্ষণ পরে আবার চেষ্টা করুন।';
    if (m.contains('network') || m.contains('socket') || m.contains('failed host lookup')) return 'ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।';
    return 'অ্যাকাউন্ট তৈরি/লগইন হয়নি। কারণ: ${e.message}';
  }

  Future<void> submit() async {
    FocusScope.of(context).unfocus();
    final mail = email.text.trim();
    if (!mail.contains('@') || !mail.contains('.')) {
      setState(() { message = 'সঠিক ইমেইল লিখুন।'; success = false; });
      return;
    }
    if (password.text.length < 6) {
      setState(() { message = 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের দিন।'; success = false; });
      return;
    }
    if (signup && name.text.trim().length < 2) {
      setState(() { message = 'আপনার পুরো নাম লিখুন।'; success = false; });
      return;
    }
    if (signup && phone.text.trim().replaceAll(RegExp(r'[^0-9]'), '').length < 10) {
      setState(() { message = 'সঠিক মোবাইল নম্বর লিখুন।'; success = false; });
      return;
    }

    setState(() { loading = true; message = ''; success = false; verificationPending = false; });
    try {
      final auth = Supabase.instance.client.auth;
      if (signup) {
        final response = await auth.signUp(
          email: mail,
          password: password.text,
          data: {
            'full_name': name.text.trim(),
            'name': name.text.trim(),
            'phone': phone.text.trim(),
            'role': 'customer',
          },
        );
        if (!mounted) return;
        setState(() {
          success = true;
          verificationPending = response.session == null;
          message = response.session == null
            ? 'অ্যাকাউন্ট তৈরির অনুরোধ সফল হয়েছে। ইমেইলের Inbox/Spam-এ গিয়ে Ride BD-এর verification link চাপুন। তারপর এখানে লগইন করুন।'
            : 'অ্যাকাউন্ট তৈরি হয়েছে। Ride BD-তে স্বাগতম!';
        });
      } else {
        await auth.signInWithPassword(email: mail, password: password.text);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() { message = friendlyAuthError(e); success = false; });
    } catch (e) {
      if (mounted) setState(() { message = 'সংযোগ বা সার্ভারে সমস্যা হয়েছে। ইন্টারনেট দেখে আবার চেষ্টা করুন। বিস্তারিত: $e'; success = false; });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> resendVerification() async {
    final mail = email.text.trim();
    if (mail.isEmpty || !mail.contains('@')) {
      setState(() { message = 'আগে আপনার অ্যাকাউন্টের ইমেইল লিখুন।'; success = false; });
      return;
    }
    setState(() { loading = true; message = ''; success = false; });
    try {
      await Supabase.instance.client.auth.resend(type: OtpType.signup, email: mail);
      if (!mounted) return;
      setState(() { message = 'ভেরিফিকেশন ইমেইল আবার পাঠানোর অনুরোধ হয়েছে। Inbox, Spam ও Promotions ফোল্ডার দেখুন।'; success = true; });
    } on AuthException catch (e) {
      if (mounted) setState(() { message = friendlyAuthError(e); success = false; });
    } catch (e) {
      if (mounted) setState(() { message = 'ইমেইল পাঠানো যায়নি। বিস্তারিত: $e'; success = false; });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  InputDecoration decoration(String label) => InputDecoration(
    labelText: label,
    border: const OutlineInputBorder(),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ride BD')),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.two_wheeler, size: 64),
      Text(signup ? 'নতুন Customer অ্যাকাউন্ট' : 'লগইন', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text(signup ? 'আপনার তথ্য দিয়ে Ride BD-তে যোগ দিন' : 'আপনার Ride BD অ্যাকাউন্টে প্রবেশ করুন', textAlign: TextAlign.center),
      const SizedBox(height: 20),
      if (signup) ...[
        TextField(controller: name, textCapitalization: TextCapitalization.words, decoration: decoration('আপনার পুরো নাম')),
        const SizedBox(height: 12),
        TextField(controller: phone, keyboardType: TextInputType.phone, decoration: decoration('মোবাইল নম্বর')),
        const SizedBox(height: 12),
      ],
      TextField(controller: email, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: decoration('ইমেইল')),
      const SizedBox(height: 12),
      TextField(
        controller: password,
        obscureText: hidePassword,
        decoration: decoration('পাসওয়ার্ড').copyWith(
          helperText: 'কমপক্ষে ৬ অক্ষর',
          suffixIcon: IconButton(
            onPressed: () => setState(() => hidePassword = !hidePassword),
            icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off),
          ),
        ),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: loading ? null : submit,
        child: Text(loading ? 'অপেক্ষা করুন...' : signup ? 'অ্যাকাউন্ট তৈরি করুন' : 'লগইন'),
      ),
      if (verificationPending) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: loading ? null : resendVerification,
          icon: const Icon(Icons.mark_email_unread_outlined),
          label: const Text('ভেরিফিকেশন ইমেইল আবার পাঠান'),
        ),
      ],
      TextButton(
        onPressed: loading ? null : () => setState(() { signup = !signup; message = ''; success = false; verificationPending = false; }),
        child: Text(signup ? 'আগে অ্যাকাউন্ট আছে? লগইন করুন' : 'নতুন অ্যাকাউন্ট তৈরি করুন'),
      ),
      if (message.isNotEmpty) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: success ? Colors.green.withValues(alpha: 0.10) : Colors.orange.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ],
    ]),
  );
}
