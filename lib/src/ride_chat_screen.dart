import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class RideChatScreen extends StatefulWidget {
  const RideChatScreen({super.key, required this.rideId, required this.title});
  final String rideId;
  final String title;

  @override
  State<RideChatScreen> createState() => _RideChatScreenState();
}

class _RideChatScreenState extends State<RideChatScreen> {
  final _db = Supabase.instance.client;
  final _message = TextEditingController();
  bool _sending = false;
  late final Stream<List<Map<String, dynamic>>> _messages;

  @override
  void initState() {
    super.initState();
    _messages = _db.from('rbd_ride_messages')
        .stream(primaryKey: ['id'])
        .eq('ride_id', widget.rideId)
        .order('created_at');
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final text = _message.text.trim();
    final user = _db.auth.currentUser;
    if (text.isEmpty || user == null || _sending) return;
    setState(() => _sending = true);
    try {
      final inserted = await _db.from('rbd_ride_messages').insert({
        'ride_id': widget.rideId,
        'sender_user_id': user.id,
        'message_text': text,
      }).select('id').single();
      await _notifyMessage(inserted['id'].toString());
      _message.clear();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('মেসেজ পাঠানো যায়নি: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendPhoto() async {
    final user = _db.auth.currentUser;
    if (user == null || _sending) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery, imageQuality: 78, maxWidth: 1280,
    );
    if (picked == null) return;
    final extension = picked.name.split('.').last.toLowerCase();
    final mime = switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => '',
    };
    if (mime.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('JPG, PNG অথবা WEBP ছবি দিন।')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      final path = '${widget.rideId}/${user.id}/${DateTime.now().microsecondsSinceEpoch}.$extension';
      await _db.storage.from('rbd-ride-chat').uploadBinary(
        path, await picked.readAsBytes(),
        fileOptions: FileOptions(contentType: mime, upsert: false),
      );
      final inserted = await _db.from('rbd_ride_messages').insert({
        'ride_id': widget.rideId,
        'sender_user_id': user.id,
        'attachment_path': path,
      }).select('id').single();
      await _notifyMessage(inserted['id'].toString());
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ছবি পাঠানো যায়নি: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _notifyMessage(String messageId) async {
    try {
      final result = await _db.functions.invoke(
        'notify-chat-message',
        body: {'ride_id': widget.rideId, 'message_id': messageId},
      );
      if (result.status < 200 || result.status >= 300) {
        debugPrint('Ride BD chat notification returned HTTP ${result.status}.');
      }
    } catch (error) {
      // The chat message is already saved; a push outage must not undo it.
      debugPrint('Ride BD chat notification could not be sent: $error');
    }
  }

  Future<void> _callOtherParty() async {
    try {
      final phone = await _db.rpc(
        'rbd_ride_chat_counterparty_phone',
        params: {'p_ride_id': widget.rideId},
      );
      final value = phone?.toString().trim() ?? '';
      if (value.isEmpty) throw Exception('অন্য পক্ষের ফোন নম্বর পাওয়া যায়নি।');
      final uri = Uri(scheme: 'tel', path: value);
      if (!await launchUrl(uri)) throw Exception('ফোন অ্যাপ খোলা যায়নি।');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('কল করা যাচ্ছে না: $e')),
      );
    }
  }

  Future<String?> _signedPhoto(String path) async {
    try {
      return await _db.storage.from('rbd-ride-chat').createSignedUrl(path, 900);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = _db.auth.currentUser?.id;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'ফোন কল (বর্তমানে ফোন অ্যাপ)',
            onPressed: _callOtherParty,
            icon: const Icon(Icons.call_rounded),
          ),
        ],
      ),
      body: Column(children: [
        Container(
          width: double.infinity,
          color: const Color(0xFFF2ECFF),
          padding: const EdgeInsets.all(10),
          child: const Text(
            'এই কথোপকথন শুধু এই রাইডের যাত্রী ও নির্ধারিত ড্রাইভারের জন্য।',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xFF5B3B8A)),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _messages,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Chat লোড হয়নি: ${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = snapshot.data!;
              if (rows.isEmpty) {
                return const Center(child: Text('কথা শুরু করুন।'));
              }
              return ListView.builder(
                reverse: false,
                padding: const EdgeInsets.all(14),
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final row = rows[index];
                  final mine = row['sender_user_id'] == me;
                  final text = row['message_text']?.toString();
                  final path = row['attachment_path']?.toString();
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 290),
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: mine ? const Color(0xFFE9DDFF) : const Color(0xFFF1F2F5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (path != null)
                            FutureBuilder<String?>(
                              future: _signedPhoto(path),
                              builder: (context, photo) => photo.data == null
                                  ? const SizedBox(
                                      width: 170, height: 100,
                                      child: Center(child: CircularProgressIndicator()),
                                    )
                                  : ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(photo.data!, width: 240, fit: BoxFit.cover),
                                    ),
                            ),
                          if (text != null) Text(text),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            child: Row(children: [
              IconButton(
                tooltip: 'ছবি পাঠান',
                onPressed: _sending ? null : _sendPhoto,
                icon: const Icon(Icons.photo_library_outlined),
              ),
              Expanded(
                child: TextField(
                  controller: _message,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendText(),
                  decoration: const InputDecoration(
                    hintText: 'মেসেজ লিখুন…',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                onPressed: _sending ? null : _sendText,
                icon: _sending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send_rounded),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
