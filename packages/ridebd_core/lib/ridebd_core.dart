import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RideBdCore {
  static Future<void> initialize() async {
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_ANON_KEY');
    if (url.isEmpty || key.isEmpty) {
      throw StateError('SUPABASE_URL and SUPABASE_ANON_KEY must be supplied with --dart-define.');
    }
    await Supabase.initialize(url: url, anonKey: key);
    // Push is optional at startup: missing Firebase configuration must never
    // prevent sign-in, booking, chat, or other core app functions.
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(rideBdFirebaseBackgroundHandler);
      FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        _saveDeviceToken(token);
      });
      db.auth.onAuthStateChange.listen((event) {
        if (event.session != null) _registerPushToken();
      });
      if (db.auth.currentSession != null) _registerPushToken();
    } catch (_) {}
  }

  static Future<void> _registerPushToken() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final user = db.auth.currentUser;
      if (user == null) return;
      final permission = await FirebaseMessaging.instance.requestPermission(
        alert: true, badge: true, sound: true,
      );
      if (permission.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) await _saveDeviceToken(token);
    } catch (_) {}
  }

  static Future<void> _saveDeviceToken(String token) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final user = db.auth.currentUser;
    if (user == null) return;
    try {
      await db.from('rbd_device_tokens').upsert({
        'user_id': user.id,
        'device_token': token,
        'platform': 'android',
        'is_active': true,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'last_seen_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,device_token');
    } catch (_) {}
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


/// Ride-scoped two-way text and photo chat. Database RLS re-checks
/// participant identity and active ride status for every read/write.
class RideBdChatScreen extends StatefulWidget {
  const RideBdChatScreen({super.key, required this.rideId});
  final String rideId;

  @override
  State<RideBdChatScreen> createState() => _RideBdChatScreenState();
}

class _RideBdChatScreenState extends State<RideBdChatScreen> {
  final _text = TextEditingController();
  final _picker = ImagePicker();
  bool _checking = true;
  bool _allowed = false;
  bool _sending = false;
  String _notice = '';

  @override
  void initState() {
    super.initState();
    _checkAccess();
  }

  Future<void> _checkAccess() async {
    try {
      final allowed = await RideBdCore.db.rpc(
        'rbd_is_active_ride_chat_participant',
        params: {'p_ride_id': widget.rideId},
      );
      if (mounted) setState(() { _allowed = allowed == true; _checking = false; });
    } catch (e) {
      if (mounted) setState(() { _notice = 'চ্যাট যাচাই করা যায়নি: $e'; _checking = false; });
    }
  }

  Future<void> _notify(String messageId) async {
    try {
      await RideBdCore.db.functions.invoke('notify-chat-message', body: {
        'ride_id': widget.rideId,
        'message_id': messageId,
      });
    } catch (_) {
      if (mounted) setState(() => _notice = 'মেসেজ পাঠানো হয়েছে; নোটিফিকেশন পাঠানো যায়নি।');
    }
  }

  Future<void> _sendText() async {
    final value = _text.text.trim();
    if (value.isEmpty || value.length > 2000 || _sending || !_allowed) return;
    setState(() { _sending = true; _notice = ''; });
    try {
      final user = RideBdCore.db.auth.currentUser;
      if (user == null) throw StateError('লগইন সেশন পাওয়া যায়নি');
      final row = await RideBdCore.db.from('rbd_ride_messages').insert({
        'ride_id': widget.rideId,
        'sender_user_id': user.id,
        'message_text': value,
      }).select('id').single();
      _text.clear();
      await _notify(row['id'].toString());
    } catch (e) {
      if (mounted) setState(() => _notice = 'মেসেজ পাঠানো যায়নি: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendPhoto() async {
    if (_sending || !_allowed) return;
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
        maxWidth: 1600,
      );
      if (picked == null) return;
      final ext = picked.name.toLowerCase().split('.').last;
      final mime = switch (ext) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      final user = RideBdCore.db.auth.currentUser;
      if (user == null) throw StateError('লগইন সেশন পাওয়া যায়নি');
      setState(() { _sending = true; _notice = ''; });
      final path = '${widget.rideId}/${user.id}/${DateTime.now().microsecondsSinceEpoch}.${mime == 'image/png' ? 'png' : mime == 'image/webp' ? 'webp' : 'jpg'}';
      await RideBdCore.db.storage.from('rbd-ride-chat').uploadBinary(
        path,
        await picked.readAsBytes(),
        fileOptions: FileOptions(contentType: mime, upsert: false),
      );
      try {
        final row = await RideBdCore.db.from('rbd_ride_messages').insert({
          'ride_id': widget.rideId,
          'sender_user_id': user.id,
          'attachment_path': path,
        }).select('id').single();
        await _notify(row['id'].toString());
      } catch (_) {
        await RideBdCore.db.storage.from('rbd-ride-chat').remove([path]);
        rethrow;
      }
    } catch (e) {
      if (mounted) setState(() => _notice = 'ছবি পাঠানো যায়নি: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _callCounterparty() async {
    try {
      final phone = await RideBdCore.db.rpc(
        'rbd_ride_chat_counterparty_phone',
        params: {'p_ride_id': widget.rideId},
      );
      if (phone == null || phone.toString().trim().isEmpty) {
        throw StateError('এই রাইডের জন্য ফোন নম্বর পাওয়া যায়নি');
      }
      final uri = Uri(scheme: 'tel', path: phone.toString());
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('ফোন অ্যাপ খোলা যায়নি');
      }
    } catch (e) {
      if (mounted) setState(() => _notice = 'কল করা যায়নি: $e');
    }
  }

  Future<String> _photoUrl(String path) =>
      RideBdCore.db.storage.from('rbd-ride-chat').createSignedUrl(path, 300);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userId = RideBdCore.db.auth.currentUser?.id;
    return Scaffold(
      appBar: AppBar(title: const Text('রাইড চ্যাট'), actions: [if (_allowed) IconButton(onPressed: _callCounterparty, icon: const Icon(Icons.call), tooltip: 'কল করুন')]),
      body: _checking
          ? const Center(child: CircularProgressIndicator())
          : !_allowed
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_notice.isEmpty
                      ? 'ড্রাইভার রাইড গ্রহণ করলে এবং রাইড চালু থাকলে চ্যাট ব্যবহার করা যাবে।'
                      : _notice, textAlign: TextAlign.center),
                ))
              : Column(children: [
                  Expanded(
                    child: StreamBuilder<List<Map<String, dynamic>>>(
                      stream: RideBdCore.db.from('rbd_ride_messages')
                          .stream(primaryKey: ['id'])
                          .eq('ride_id', widget.rideId)
                          .order('created_at'),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Center(child: Text('চ্যাট লোড করা যায়নি।'));
                        }
                        if (!snapshot.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final rows = snapshot.data!;
                        if (rows.isEmpty) {
                          return const Center(child: Text('এই রাইডে এখনো কোনো মেসেজ নেই।'));
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: rows.length,
                          itemBuilder: (context, index) {
                            final row = rows[index];
                            final mine = row['sender_user_id'] == userId;
                            final path = row['attachment_path'] as String?;
                            return Align(
                              alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                              child: Container(
                                constraints: const BoxConstraints(maxWidth: 300),
                                margin: const EdgeInsets.symmetric(vertical: 5),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: mine ? const Color(0xFFE8E1FF) : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: path != null
                                    ? FutureBuilder<String>(
                                        future: _photoUrl(path),
                                        builder: (context, photo) => photo.hasData
                                            ? ClipRRect(
                                                borderRadius: BorderRadius.circular(10),
                                                child: Image.network(photo.data!, width: 240, fit: BoxFit.cover),
                                              )
                                            : const SizedBox(width: 220, height: 130,
                                                child: Center(child: CircularProgressIndicator())),
                                      )
                                    : Text(row['message_text']?.toString() ?? ''),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  if (_notice.isNotEmpty)
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(_notice, style: const TextStyle(color: Colors.red))),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                      child: Row(children: [
                        IconButton(
                          onPressed: _sending ? null : _sendPhoto,
                          icon: const Icon(Icons.photo_library_outlined),
                          tooltip: 'ছবি পাঠান',
                        ),
                        Expanded(
                          child: TextField(
                            controller: _text,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 2000,
                            decoration: const InputDecoration(
                              hintText: 'মেসেজ লিখুন',
                              counterText: '',
                              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                            onSubmitted: (_) => _sendText(),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          onPressed: _sending ? null : _sendText,
                          icon: _sending
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.send_rounded),
                        ),
                      ]),
                    ),
                  ),
                ]),
    );
  }
}


@pragma('vm:entry-point')
Future<void> rideBdFirebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}
