import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'home_screen.dart';
import 'ride_api.dart';
import 'firebase_push_service.dart';

class PathaoStyleCustomerHome extends StatefulWidget {
  const PathaoStyleCustomerHome({super.key});
  @override
  State<PathaoStyleCustomerHome> createState() => _PathaoStyleCustomerHomeState();
}

class _PathaoStyleCustomerHomeState extends State<PathaoStyleCustomerHome> {
  int tab = 0;
  static const red = Color(0xFFE53935);
  static const ink = Color(0xFF20252B);
  static const muted = Color(0xFF687078);

  void book() => Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
    Scaffold(appBar: AppBar(title: const Text('রাইড বুক করুন')), body: const SafeArea(child: CustomerBookingPanel()))));
  void account() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _CustomerAccountPage()));

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[_home(), const _OffersPage(), const _ActivityPage(), const _InboxPage()];
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: Colors.white, surfaceTintColor: Colors.white, titleSpacing: 18,
        title: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFF4B168C), borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.route_rounded, color: Colors.white)),
          const SizedBox(width: 10), const Text('Ride BD', style: TextStyle(fontWeight: FontWeight.w900, color: ink)),
        ]),
        actions: [
          const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Text('৳ 0 পেমেন্ট', style: TextStyle(color: ink, fontWeight: FontWeight.w700))),
          IconButton(onPressed: account, icon: const Icon(Icons.account_circle_outlined, color: red, size: 30)),
          const SizedBox(width: 5),
        ],
      ),
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v),
        backgroundColor: Colors.white, indicatorColor: const Color(0xFFFFE9E8),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: red), label: 'হোম'),
          NavigationDestination(icon: Icon(Icons.local_offer_outlined), selectedIcon: Icon(Icons.local_offer, color: red), label: 'অফার'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long, color: red), label: 'অ্যাক্টিভিটি'),
          NavigationDestination(icon: Icon(Icons.mail_outline), selectedIcon: Icon(Icons.mail, color: red), label: 'ইনবক্স'),
        ],
      ),
    );
  }

  Widget _home() => ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
    InkWell(onTap: book, borderRadius: BorderRadius.circular(22), child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF4B168C), Color(0xFF742DB4)]), borderRadius: BorderRadius.circular(22)),
      child: const Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Ride BD-তে স্বাগতম!', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
          SizedBox(height: 6), Text('নিরাপদ, দ্রুত ও সাশ্রয়ী রাইড বুক করুন', style: TextStyle(color: Colors.white70)),
          SizedBox(height: 14), Text('এখনই রাইড বুক করুন  ›', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        ])),
        Icon(Icons.location_on_rounded, size: 64, color: Colors.white),
      ]),
    )),
    const SizedBox(height: 22),
    const Text('আপনি কোথায় যাবেন?', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: ink)),
    const SizedBox(height: 12),
    Row(children: [
      Expanded(child: _vehicle('বাইক', 'দ্রুত ও সাশ্রয়ী রাইড', Icons.two_wheeler, const Color(0xFFFFF0E9))),
      const SizedBox(width: 12),
      Expanded(child: _vehicle('কার', 'আরামদায়ক যাত্রা', Icons.directions_car_filled, const Color(0xFFEAF2FF))),
    ]),
    const SizedBox(height: 12),
    _vehicle('সিএনজি', 'পরিবার ও দৈনন্দিন যাত্রার জন্য', Icons.electric_rickshaw, const Color(0xFFEAF8EF), wide: true),
    const SizedBox(height: 22),
    Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: const Color(0xFFFFE8E6), borderRadius: BorderRadius.circular(22)),
      child: const Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Ride BD অফার', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: ink)),
          SizedBox(height: 6), Text('আপনার যাত্রায় বিশেষ সুবিধা ও অফার দেখুন', style: TextStyle(color: muted)),
        ])),
        Icon(Icons.card_giftcard_rounded, size: 54, color: red),
      ])),
    const SizedBox(height: 18),
    const Text('দ্রুত অ্যাকশন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: ink)),
    const SizedBox(height: 10),
    Row(children: [
      Expanded(child: _quick(Icons.history, 'রাইড হিস্ট্রি', () => setState(() => tab = 2))),
      Expanded(child: _quick(Icons.support_agent, 'সাহায্য', account)),
      Expanded(child: _quick(Icons.inbox_outlined, 'ইনবক্স', () => setState(() => tab = 3))),
    ]),
  ]);

  Widget _vehicle(String title, String subtitle, IconData icon, Color tint, {bool wide = false}) => InkWell(
    onTap: book, borderRadius: BorderRadius.circular(20),
    child: Container(width: wide ? double.infinity : null, padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFECEFF2)), boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 10, offset: Offset(0, 4))]),
      child: Row(children: [
        Container(width: 58, height: 58, decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(17)), child: Icon(icon, size: 34, color: ink)),
        const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: ink)),
          const SizedBox(height: 4), Text(subtitle, style: const TextStyle(fontSize: 12, color: muted)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: red, size: 28),
      ]),
    ),
  );

  Widget _quick(IconData icon, String label, VoidCallback action) => InkWell(onTap: action, child: Column(children: [
    CircleAvatar(radius: 25, backgroundColor: const Color(0xFFFFEFEE), child: Icon(icon, color: red)),
    const SizedBox(height: 7), Text(label, style: const TextStyle(fontSize: 12, color: ink, fontWeight: FontWeight.w700)),
  ]));
}

class _OffersPage extends StatelessWidget {
  const _OffersPage();
  @override
  Widget build(BuildContext context) => const _InfoPage(title: 'অফার', icon: Icons.local_offer_outlined, message: 'Ride BD-এর সক্রিয় অফার এখানে দেখা যাবে।');
}

class _ActivityPage extends StatelessWidget {
  const _ActivityPage();
  @override
  Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
    future: RideApi.customerRideHistory(),
    builder: (context, s) {
      if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (s.hasError) return const _InfoPage(title: 'অ্যাক্টিভিটি', icon: Icons.history, message: 'রাইড হিস্ট্রি লোড করা যায়নি।');
      final rows = s.data ?? [];
      if (rows.isEmpty) return const _InfoPage(title: 'অ্যাক্টিভিটি', icon: Icons.history, message: 'এখনো কোনো রাইড নেই।');
      return ListView(padding: const EdgeInsets.all(16), children: [
        const Text('আপনার রাইড', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        ...rows.map((r) => Card(child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.directions_car)),
          title: Text((r['pickup_address'] ?? 'Pickup').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text((r['destination_address'] ?? 'Destination').toString() + ' • ' + (r['status'] ?? '').toString()),
          trailing: Text('৳' + (r['fare'] ?? r['estimated_fare'] ?? '—').toString()),
        ))),
      ]);
    },
  );
}

class _InboxPage extends StatelessWidget {
  const _InboxPage();
  @override
  Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
    future: RideApi.myNotifications(),
    builder: (context, s) {
      if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (s.hasError) return const _InfoPage(title: 'ইনবক্স', icon: Icons.mail_outline, message: 'নোটিফিকেশন লোড করা যায়নি।');
      final rows = s.data ?? [];
      if (rows.isEmpty) return const _InfoPage(title: 'ইনবক্স', icon: Icons.mail_outline, message: 'আপনার নতুন কোনো নোটিফিকেশন নেই।');
      return ListView(padding: const EdgeInsets.all(16), children: [
        const Text('নোটিফিকেশন', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        ...rows.map((r) => Card(child: ListTile(
          leading: Icon(r['is_read'] == true ? Icons.mail_outline : Icons.mark_email_unread, color: const Color(0xFFE53935)),
          title: Text((r['title'] ?? 'Ride BD').toString()), subtitle: Text((r['message'] ?? '').toString()),
        ))),
      ]);
    },
  );
}

class _CustomerAccountPage extends StatelessWidget {
  const _CustomerAccountPage();
  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final meta = user?.userMetadata ?? {};
    final name = (meta['full_name'] ?? meta['name'] ?? 'সম্মানিত যাত্রী').toString();
    return Scaffold(appBar: AppBar(title: const Text('অ্যাকাউন্ট ও সেটিংস')), body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF9E351E), Color(0xFFE35A3B)]), borderRadius: BorderRadius.circular(22)),
        child: Row(children: [
          const CircleAvatar(radius: 30, child: Icon(Icons.person, size: 34)), const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
            Text(user?.email ?? '', style: const TextStyle(color: Colors.white70)),
            Text(user?.phone ?? '', style: const TextStyle(color: Colors.white70)),
          ])),
        ])),
      const SizedBox(height: 18),
      _AccountItem(icon: Icons.person_outline, title: 'প্রোফাইল ও অ্যাকাউন্ট'),
      _AccountItem(icon: Icons.bookmark_outline, title: 'সেভ করা ঠিকানা'),
      _AccountItem(icon: Icons.language, title: 'ভাষা'),
      _AccountItem(icon: Icons.shield_outlined, title: 'নিরাপত্তা ও অনুমতি'),
      _AccountItem(icon: Icons.support_agent, title: 'সাহায্য ও সাপোর্ট'),
      _AccountItem(icon: Icons.policy_outlined, title: 'নীতিমালা'),
      ListTile(leading: const Icon(Icons.logout), title: const Text('লগআউট'), onTap: () => RideBdPushService.signOut()),
    ]));
  }
}

class _AccountItem extends StatelessWidget {
  const _AccountItem({required this.icon, required this.title});
  final IconData icon; final String title;
  @override
  Widget build(BuildContext context) => ListTile(leading: Icon(icon, color: const Color(0xFF66717B)), title: Text(title), trailing: const Icon(Icons.chevron_right));
}

class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.title, required this.icon, required this.message});
  final String title; final IconData icon; final String message;
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 58, color: const Color(0xFFE53935)), const SizedBox(height: 14),
    Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)), const SizedBox(height: 8),
    Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF687078))),
  ])));
}
