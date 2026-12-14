import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'role_aware_home.dart';

const rideBdAppRole = String.fromEnvironment('RIDE_BD_APP_ROLE', defaultValue: 'customer');


class RideBdBrandMark extends StatelessWidget {
  const RideBdBrandMark({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) {
    final isCustomer = rideBdAppRole == 'customer';
    return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: isCustomer ? const [Color(0xFF6D28D9), Color(0xFF3B0764)] : const [Color(0xFF0B55B7), Color(0xFF082D68)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(size * .30),
      border: Border.all(color: Colors.white.withValues(alpha: .40), width: 1.2),
      boxShadow: [
        BoxShadow(color: (rideBdAppRole == 'customer' ? const Color(0xFF6D28D9) : const Color(0xFF082D68)).withValues(alpha: .22), blurRadius: size * .18, offset: Offset(0, size * .08)),
      ],
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Icon(Icons.route_rounded, color: Colors.white, size: size * .66),
        Positioned(
          top: size * .035,
          right: size * .10,
          child: Icon(Icons.location_on_rounded, color: const Color(0xFFE5252A), size: size * .43),
        ),
        Positioned(
          left: size * .10,
          bottom: size * .08,
          child: Icon(Icons.directions_car_filled_rounded, color: Colors.white, size: size * .30),
        ),
      ],
    ),
  );
  }
}

class RideBdApp extends StatelessWidget {
  const RideBdApp({super.key, this.configurationMissing = false});
  final bool configurationMissing;

  @override
  Widget build(BuildContext context) {
    final isCustomer = rideBdAppRole == 'customer';
    final primary = isCustomer ? const Color(0xFF6D28D9) : const Color(0xFF155EEF);
    final secondary = isCustomer ? const Color(0xFFEC4899) : const Color(0xFFFF8A34);
    final pageBackground = isCustomer ? const Color(0xFFFAF7FF) : const Color(0xFFF5F7FB);
    final ink = isCustomer ? const Color(0xFF32105E) : const Color(0xFF172B4D);
    return MaterialApp(
    title: rideBdAppRole == 'admin' ? 'Ride BD Admin' : rideBdAppRole == 'driver' ? 'Ride BD সম্মানিত ড্রাইভার' : 'Ride BD – সম্মানিত যাত্রী',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: secondary,
        surface: Colors.white,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: pageBackground,
      useMaterial3: true,
      appBarTheme: AppBarTheme(
        backgroundColor: pageBackground, foregroundColor: ink,
        centerTitle: false, elevation: 0, scrolledUnderElevation: 1,
        titleTextStyle: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: ink),
      ),
      cardTheme: CardThemeData(
        color: Colors.white, elevation: 2, shadowColor: Color(0x14172B4D),
        margin: EdgeInsets.symmetric(vertical: 7),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(22))),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 17),
        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(17)), borderSide: BorderSide(color: Color(0xFFE3E9F2))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(17)), borderSide: BorderSide(color: Color(0xFFE3E9F2))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(17)), borderSide: BorderSide(color: primary, width: 1.8)),
      ),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        backgroundColor: primary, foregroundColor: Colors.white,
        minimumSize: Size(52, 54), shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(17))),
        textStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
      )),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
        foregroundColor: primary, minimumSize: Size(48, 50),
        side: BorderSide(color: Color(0xFFD5DFF0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
      )),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white, indicatorColor: isCustomer ? Color(0xFFF0E7FF) : Color(0xFFE7EEFF),
      ),
    ),
    home: configurationMissing ? const _ConfigurationScreen() : const _SessionRouter(),
    );
  }
}

class _LoginVehicleBadge extends StatelessWidget {
  const _LoginVehicleBadge({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white.withValues(alpha: .25))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: Colors.white, size: 18), const SizedBox(width: 6), Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .8))]),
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
  const _LoginScreen();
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
          'app': 'ride_bd',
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
    appBar: AppBar(title: Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 38, height: 38, decoration: BoxDecoration(color: rideBdAppRole == 'customer' ? const Color(0xFF6D28D9) : const Color(0xFF155EEF), borderRadius: BorderRadius.circular(13)), child: const RideBdBrandMark(size: 38)),
      const SizedBox(width: 10), const Text('Ride BD'),
    ])),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      Container(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: rideBdAppRole == 'customer' ? const [Color(0xFF3B0764), Color(0xFF7C3AED), Color(0xFFB45CF4)] : const [Color(0xFF123B82), Color(0xFF155EEF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(children: [
          Container(width: 76, height: 76, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(24)), child: const RideBdBrandMark(size: 76)),
          const SizedBox(height: 13),
          const Text('Ride BD', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: .4)),
          const SizedBox(height: 5),
          const Text('আপনার যাত্রা, আমাদের দায়িত্ব', style: TextStyle(color: Colors.white, fontSize: 14)),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _LoginVehicleBadge(icon: Icons.two_wheeler_rounded, label: 'BIKE'),
            const SizedBox(width: 12),
            _LoginVehicleBadge(icon: Icons.directions_car_rounded, label: 'CAR'),
          ]),
        ]),
      ),
      const SizedBox(height: 24),
      Text(signup ? (rideBdAppRole == 'driver' ? 'নতুন Driver অ্যাকাউন্ট' : 'নতুন Customer অ্যাকাউন্ট') : 'স্বাগতম!', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: rideBdAppRole == 'customer' ? const Color(0xFF32105E) : const Color(0xFF172B4D))),
      const SizedBox(height: 8),
      Text(signup ? (rideBdAppRole == 'driver' ? 'আপনার তথ্য দিয়ে Driver হিসেবে Ride BD-তে যোগ দিন' : 'আপনার তথ্য দিয়ে Ride BD-তে যোগ দিন') : 'লগইন করে আপনার পরবর্তী যাত্রা শুরু করুন', textAlign: TextAlign.center, style: TextStyle(color: rideBdAppRole == 'customer' ? const Color(0xFF78658F) : const Color(0xFF687A74))),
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
      const SizedBox(height: 4),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 4,
        children: [
          TextButton(
            onPressed: () async {
              await launchUrl(
                Uri.parse('https://autocarebangladesh.github.io/Ride-bd/legal/privacy.html'),
                mode: LaunchMode.externalApplication,
              );
            },
            child: const Text('গোপনীয়তা নীতি'),
          ),
          TextButton(
            onPressed: () async {
              await launchUrl(
                Uri.parse('https://autocarebangladesh.github.io/Ride-bd/legal/terms.html'),
                mode: LaunchMode.externalApplication,
              );
            },
            child: const Text('ব্যবহারের শর্ত'),
          ),
        ],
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
