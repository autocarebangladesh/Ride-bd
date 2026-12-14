import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'firebase_push_service.dart';
import 'home_screen.dart';
import 'ride_api.dart';

/// Customer-facing navigation inspired by familiar ride-hailing patterns.
/// Booking, fares and ride operations remain in the existing booking module.
class CustomerExperienceShell extends StatefulWidget {
  const CustomerExperienceShell({super.key});

  @override
  State<CustomerExperienceShell> createState() => _CustomerExperienceShellState();
}

class _CustomerExperienceShellState extends State<CustomerExperienceShell> {
  int selectedIndex = 0;

  static const _ink = Color(0xFF20242B);
  static const _muted = Color(0xFF68717D);
  static const _red = Color(0xFFE53935);

  void openAccount() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => const _CustomerAccountPage(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const CustomerBookingPanel(),
      const _OffersPage(),
      const _ActivityPage(),
      const _InboxPage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        titleSpacing: 18,
        title: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _red,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.route_rounded, color: Colors.white, size: 25),
          ),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Ride BD', style: TextStyle(
                color: _ink, fontSize: 20, fontWeight: FontWeight.w900,
              )),
              Text('সম্মানিত যাত্রী', style: TextStyle(
                color: _muted, fontSize: 11, fontWeight: FontWeight.w500,
              )),
            ],
          ),
        ]),
        actions: [
          IconButton(
            tooltip: 'অ্যাকাউন্ট ও সেটিংস',
            onPressed: openAccount,
            icon: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0EF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF3C8C5)),
              ),
              child: const Icon(Icons.person_outline_rounded, color: _red),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(index: selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => setState(() => selectedIndex = index),
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFFFE9E7),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: _red),
            label: 'হোম',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_offer_outlined),
            selectedIcon: Icon(Icons.local_offer_rounded, color: _red),
            label: 'অফার',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded, color: _red),
            label: 'অ্যাক্টিভিটি',
          ),
          NavigationDestination(
            icon: Icon(Icons.mail_outline_rounded),
            selectedIcon: Icon(Icons.mail_rounded, color: _red),
            label: 'ইনবক্স',
          ),
        ],
      ),
    );
  }
}

class _OffersPage extends StatelessWidget {
  const _OffersPage();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFE9E7), Color(0xFFFFF7F5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.card_giftcard_rounded, color: Color(0xFFE53935), size: 36),
            SizedBox(height: 12),
            Text('Ride BD অফার', style: TextStyle(
              fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF252525),
            )),
            SizedBox(height: 7),
            Text('নতুন অফার ও ছাড় এখানে দেখতে পাবেন। শুধুমাত্র Admin কর্তৃক চালু করা অফারই প্রযোজ্য হবে।',
              style: TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF62666D))),
          ],
        ),
      ),
      const SizedBox(height: 16),
      const Card(
        child: ListTile(
          leading: Icon(Icons.info_outline_rounded, color: Color(0xFFE53935)),
          title: Text('বর্তমানে কোনো অফার ঘোষণা করা হয়নি'),
          subtitle: Text('নতুন অফার চালু হলে এই পেজে দেখানো হবে।'),
        ),
      ),
    ],
  );
}

class _ActivityPage extends StatefulWidget {
  const _ActivityPage();

  @override
  State<_ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<_ActivityPage> {
  late Future<List<dynamic>> history;

  @override
  void initState() {
    super.initState();
    history = RideApi.customerRideHistory();
  }

  Future<void> refresh() async {
    final next = RideApi.customerRideHistory();
    setState(() => history = next);
    await next;
  }

  String statusLabel(dynamic value) {
    switch (value?.toString()) {
      case 'requested': return 'ড্রাইভার খোঁজা হচ্ছে';
      case 'accepted': return 'ড্রাইভার রাইড গ্রহণ করেছেন';
      case 'driver_arriving': return 'ড্রাইভার আসছেন';
      case 'in_progress': return 'রাইড চলছে';
      case 'completed': return 'সম্পন্ন';
      case 'cancelled': return 'বাতিল';
      default: return value?.toString() ?? 'অজানা';
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: refresh,
    child: FutureBuilder<List<dynamic>>(
      future: history,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ListView(children: [
            const SizedBox(height: 100),
            const Icon(Icons.cloud_off_outlined, size: 42, color: Colors.grey),
            const SizedBox(height: 12),
            const Center(child: Text('রাইডের তথ্য পাওয়া যায়নি')),
            Center(child: TextButton(onPressed: refresh, child: const Text('আবার চেষ্টা করুন'))),
          ]);
        }
        final rows = snapshot.data ?? [];
        if (rows.isEmpty) {
          return ListView(children: const [
            SizedBox(height: 110),
            Icon(Icons.directions_car_outlined, size: 52, color: Colors.grey),
            SizedBox(height: 12),
            Center(child: Text('এখনো কোনো রাইড নেই', style: TextStyle(fontWeight: FontWeight.w700))),
            Center(child: Text('আপনার বুকিংয়ের ইতিহাস এখানে দেখা যাবে।')),
          ]);
        }
        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 6, 4, 12),
              child: Text('আপনার রাইড', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
            ),
            ...rows.map((row) {
              final item = Map<String, dynamic>.from(row as Map);
              final status = item['status'];
              final vehicle = item['vehicle_type']?.toString().toUpperCase() ?? 'RIDE';
              final fare = item['final_fare'] ?? item['estimated_fare'] ?? item['fare'];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFFFEFEE),
                    child: Icon(vehicle == 'CAR' ? Icons.directions_car : vehicle == 'CNG' ? Icons.electric_rickshaw : Icons.two_wheeler, color: const Color(0xFFE53935)),
                  ),
                  title: Text('$vehicle • ${statusLabel(status)}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${item['pickup_address'] ?? 'Pickup'} → ${item['destination_address'] ?? 'Destination'}'),
                  trailing: fare == null ? null : Text('৳$fare', style: const TextStyle(fontWeight: FontWeight.w900)),
                ),
              );
            }),
          ],
        );
      },
    ),
  );
}

class _InboxPage extends StatefulWidget {
  const _InboxPage();

  @override
  State<_InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<_InboxPage> {
  late Future<List<dynamic>> notifications;

  @override
  void initState() {
    super.initState();
    notifications = RideApi.myNotifications();
  }

  Future<void> refresh() async {
    final next = RideApi.myNotifications();
    setState(() => notifications = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: refresh,
    child: FutureBuilder<List<dynamic>>(
      future: notifications,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ListView(children: const [
            SizedBox(height: 100),
            Center(child: Text('ইনবক্স লোড করা যায়নি। নিচে টেনে আবার চেষ্টা করুন।')),
          ]);
        }
        final rows = snapshot.data ?? [];
        if (rows.isEmpty) {
          return ListView(children: const [
            SizedBox(height: 110),
            Icon(Icons.mark_email_read_outlined, size: 52, color: Colors.grey),
            SizedBox(height: 12),
            Center(child: Text('আপনার ইনবক্স খালি')),
            Center(child: Text('রাইড ও গুরুত্বপূর্ণ নোটিফিকেশন এখানে আসবে।')),
          ]);
        }
        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 6, 4, 12),
              child: Text('ইনবক্স', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
            ),
            ...rows.map((row) {
              final item = Map<String, dynamic>.from(row as Map);
              final isRead = item['is_read'] == true;
              return Card(
                child: ListTile(
                  leading: Icon(isRead ? Icons.notifications_none : Icons.notifications_active, color: isRead ? Colors.grey : const Color(0xFFE53935)),
                  title: Text(item['title']?.toString() ?? 'Ride BD Notification', style: TextStyle(fontWeight: isRead ? FontWeight.w500 : FontWeight.w800)),
                  subtitle: Text(item['message']?.toString() ?? ''),
                  trailing: isRead ? null : const Icon(Icons.circle, color: Color(0xFFE53935), size: 9),
                ),
              );
            }),
          ],
        );
      },
    ),
  );
}

class _CustomerAccountPage extends StatelessWidget {
  const _CustomerAccountPage();

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final metadata = user?.userMetadata ?? const <String, dynamic>{};
    final name = metadata['full_name']?.toString() ?? metadata['name']?.toString() ?? 'Ride BD যাত্রী';
    final phone = metadata['phone']?.toString() ?? 'মোবাইল নম্বর যোগ করা হয়নি';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('অ্যাকাউন্ট ও সেটিংস'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFB9382F), Color(0xFFE85A42)]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(children: [
              const CircleAvatar(radius: 29, backgroundColor: Colors.white, child: Icon(Icons.person, size: 34, color: Color(0xFFB9382F))),
              const SizedBox(width: 13),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(phone, style: const TextStyle(color: Colors.white)),
                  Text(user?.email ?? '', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              )),
            ]),
          ),
          const SizedBox(height: 14),
          Card(child: Column(children: [
            ListTile(leading: const Icon(Icons.person_outline), title: const Text('প্রোফাইল ও তথ্য'), subtitle: const Text('নাম, ফোন ও অ্যাকাউন্ট তথ্য')),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.bookmark_border), title: const Text('সেভ করা ঠিকানা'), subtitle: const Text('Pickup-এর পছন্দের ঠিকানা')),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.shield_outlined), title: const Text('নিরাপত্তা'), subtitle: const Text('আপনার অ্যাকাউন্ট নিরাপদ রাখুন')),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.support_agent), title: const Text('সাহায্য ও Support'), subtitle: const Text('Ride BD Support-এর সঙ্গে যোগাযোগ')),
          ])),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => RideBdPushService.signOut(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('লগআউট'),
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFE53935)),
          ),
        ],
      ),
    );
  }
}
