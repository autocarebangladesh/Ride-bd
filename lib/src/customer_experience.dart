import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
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

  void book(String vehicleType) => Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
    Scaffold(appBar: AppBar(title: const Text('রাইড বুক করুন')), body: SafeArea(child: CustomerBookingPanel(initialVehicle: vehicleType)))));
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
          const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Text('Cash Only', style: TextStyle(color: ink, fontWeight: FontWeight.w700))),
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

  Widget _home() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
    children: [
      // Cash-only equivalent of the payment banner in the supplied reference.
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 17),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1556B8), Color(0xFF2476E8)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(19),
          boxShadow: const [BoxShadow(color: Color(0x22245FC4), blurRadius: 13, offset: Offset(0, 5))],
        ),
        child: Row(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(15)),
            child: const Icon(Icons.payments_rounded, color: Colors.white, size: 29),
          ),
          const SizedBox(width: 13),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Ride BD Cash', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
            SizedBox(height: 4),
            Text('নিরাপদে যাত্রা করুন, ভাড়া পরিশোধ করুন সরাসরি ড্রাইভারকে', style: TextStyle(color: Colors.white, fontSize: 12, height: 1.35)),
          ])),
          const Icon(Icons.verified_user_outlined, color: Colors.white, size: 27),
        ]),
      ),
      const SizedBox(height: 20),
      const Text('আপনি কোথায় যাবেন?', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: ink)),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: _vehicle('bike', 'বাইক', 'দ্রুত ও সাশ্রয়ী রাইড', Icons.two_wheeler_rounded, const Color(0xFFFFF0E9))),
        const SizedBox(width: 12),
        Expanded(child: _vehicle('car', 'কার', 'আরামদায়ক যাত্রা', Icons.directions_car_filled_rounded, const Color(0xFFEAF2FF))),
      ]),
      const SizedBox(height: 12),
      _vehicle('cng', 'সিএনজি', 'সাশ্রয়ী ও নির্ভরযোগ্য যাত্রা', Icons.electric_rickshaw_rounded, const Color(0xFFEAF8EF), wide: true),
      const SizedBox(height: 22),
      InkWell(
        onTap: () => setState(() => tab = 1),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFFFF0ED), Color(0xFFFFE1DC)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(children: [
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('আপনার জন্য ওয়েলকাম অফার!', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: ink)),
              SizedBox(height: 7),
              Text('Ride BD-এর নতুন অফার ও বিশেষ সুবিধা দেখুন', style: TextStyle(color: muted, height: 1.4)),
              SizedBox(height: 13),
              Text('অফারগুলো দেখুন  ›', style: TextStyle(color: red, fontWeight: FontWeight.w900)),
            ])),
            const SizedBox(width: 10),
            Container(
              width: 82, height: 82,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .7), borderRadius: BorderRadius.circular(22)),
              child: const Icon(Icons.card_giftcard_rounded, color: red, size: 52),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 22),
      Row(children: const [
        Expanded(child: Divider(color: Color(0xFFD9DDE2))),
        Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('কুইক অ্যাকশন', style: TextStyle(color: muted, fontWeight: FontWeight.w700))),
        Expanded(child: Divider(color: Color(0xFFD9DDE2))),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: _quick(Icons.history_rounded, 'রাইড হিস্ট্রি', () => setState(() => tab = 2))),
        Expanded(child: _quick(Icons.support_agent_rounded, 'সাহায্য', account)),
        Expanded(child: _quick(Icons.mail_outline_rounded, 'ইনবক্স', () => setState(() => tab = 3))),
      ]),
    ],
  );

  Widget _vehicle(String vehicleType, String title, String subtitle, IconData icon, Color tint, {bool wide = false}) => InkWell(
    onTap: () => book(vehicleType),
    borderRadius: BorderRadius.circular(20),
    child: Container(
      width: wide ? double.infinity : null,
      constraints: BoxConstraints(minHeight: wide ? 112 : 188),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFECEFF2)),
        boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 11, offset: Offset(0, 4))],
      ),
      child: wide
        ? Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: ink)),
              const SizedBox(height: 5),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: muted)),
              const SizedBox(height: 10),
              const Text('RIDE NOW  ›', style: TextStyle(color: red, fontWeight: FontWeight.w900, fontSize: 11)),
            ])),
            Container(width: 82, height: 76, decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(18)), child: Icon(icon, size: 48, color: ink)),
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ink)),
            const SizedBox(height: 5),
            Text(subtitle, maxLines: 2, style: const TextStyle(fontSize: 12, color: muted)),
            const Spacer(),
            Align(alignment: Alignment.bottomRight, child: Container(
              width: 94, height: 88,
              decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(19)),
              child: Icon(icon, size: 61, color: ink),
            )),
            const SizedBox(height: 8),
            Row(children: const [
              Icon(Icons.local_offer_rounded, color: Color(0xFF3D9858), size: 16),
              SizedBox(width: 5),
              Text('RIDE BD', style: TextStyle(color: Color(0xFF3D9858), fontSize: 11, fontWeight: FontWeight.w900)),
            ]),
          ]),
    ),
  );

  Widget _quick(IconData icon, String label, VoidCallback action) => InkWell(
    onTap: action,
    child: Column(children: [
      CircleAvatar(radius: 25, backgroundColor: const Color(0xFFFFEFEE), child: Icon(icon, color: red)),
      const SizedBox(height: 7),
      Text(label, style: const TextStyle(fontSize: 12, color: ink, fontWeight: FontWeight.w700)),
    ]),
  );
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
          subtitle: Text((r['destination_address'] ?? 'Destination').toString() + ' • ' + (r['ride_status'] ?? '').toString()),
          trailing: Text('৳' + (r['final_fare'] ?? r['estimated_fare'] ?? '—').toString()),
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

class _CustomerAccountPage extends StatefulWidget {
  const _CustomerAccountPage();
  @override
  State<_CustomerAccountPage> createState() => _CustomerAccountPageState();
}

class _CustomerAccountPageState extends State<_CustomerAccountPage> {
  String? profileName;

  @override
  void initState() {
    super.initState();
    final user = Supabase.instance.client.auth.currentUser;
    profileName = (user?.userMetadata?['full_name'] ?? user?.userMetadata?['name'])?.toString();
    _loadProfileName();
  }

  Future<void> _loadProfileName() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final row = await Supabase.instance.client.from('rbd_profiles')
          .select('full_name').eq('id', user.id).maybeSingle();
      if (mounted && row?['full_name'] != null) {
        setState(() => profileName = row!['full_name'].toString());
      }
    } catch (_) {
      // Keep the Auth metadata fallback if the profile cannot be loaded.
    }
  }

  Future<void> _editName() async {
    final user = Supabase.instance.client.auth.currentUser;
    final controller = TextEditingController(text: profileName ?? '');
    final name = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('নাম পরিবর্তন করুন'),
      content: TextField(controller: controller, autofocus: true, maxLength: 80, decoration: const InputDecoration(labelText: 'আপনার নাম')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('বাতিল')),
        FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('সংরক্ষণ')),
      ],
    ));
    controller.dispose();
    if (name == null || name.trim().isEmpty || user == null) return;
    try {
      await Supabase.instance.client.from('rbd_profiles')
          .update({'full_name': name.trim()}).eq('id', user.id);
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(data: {'full_name': name.trim()}),
      );
      if (mounted) {
        setState(() => profileName = name.trim());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('নাম আপডেট হয়েছে')),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('নাম আপডেট হয়নি: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final meta = user?.userMetadata ?? {};
    final name = (profileName ?? meta['full_name'] ?? meta['name'] ?? 'সম্মানিত যাত্রী').toString();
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
      _AccountItem(icon: Icons.person_outline, title: 'প্রোফাইলের নাম পরিবর্তন', onTap: _editName),
      _AccountItem(icon: Icons.bookmark_outline, title: 'সেভ করা ঠিকানা', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _SavedPlacesPage()))),
      _AccountItem(icon: Icons.language, title: 'ভাষা'),
      _AccountItem(icon: Icons.shield_outlined, title: 'নিরাপত্তা ও অনুমতি'),
      _AccountItem(icon: Icons.support_agent, title: 'সাহায্য ও সাপোর্ট'),
      _AccountItem(icon: Icons.policy_outlined, title: 'নীতিমালা'),
      ListTile(leading: const Icon(Icons.logout), title: const Text('লগআউট'), onTap: () => RideBdPushService.signOut()),
    ]));
  }
}

class _SavedPlacesPage extends StatefulWidget {
  const _SavedPlacesPage();
  @override
  State<_SavedPlacesPage> createState() => _SavedPlacesPageState();
}

class _SavedPlacesPageState extends State<_SavedPlacesPage> {
  late Future<List<dynamic>> places = RideApi.mySavedPlaces();
  final label = TextEditingController();
  final address = TextEditingController();
  final lat = TextEditingController();
  final lng = TextEditingController();
  bool saving = false;

  Future<void> addPlace() async {
    final latitude = double.tryParse(lat.text.trim());
    final longitude = double.tryParse(lng.text.trim());
    if (label.text.trim().isEmpty || address.text.trim().isEmpty ||
        latitude == null || longitude == null ||
        latitude < -90 || latitude > 90 || longitude < -180 || longitude > 180) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('নাম, ঠিকানা এবং সঠিক Latitude/Longitude দিন')));
      return;
    }
    setState(() => saving = true);
    try {
      await RideApi.savePlace(label: label.text, address: address.text, latitude: latitude, longitude: longitude);
      label.clear(); address.clear(); lat.clear(); lng.clear();
      setState(() => places = RideApi.mySavedPlaces());
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ঠিকানা সংরক্ষণ হয়েছে')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ঠিকানা সংরক্ষণ হয়নি: $e')));
    } finally { if (mounted) setState(() => saving = false); }
  }

  @override
  void dispose() { label.dispose(); address.dispose(); lat.dispose(); lng.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('সেভ করা ঠিকানা')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('নতুন ঠিকানা যোগ করুন', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      TextField(controller: label, decoration: const InputDecoration(labelText: 'ঠিকানার নাম (বাসা/অফিস)')),
      TextField(controller: address, decoration: const InputDecoration(labelText: 'সম্পূর্ণ ঠিকানা')),
      OutlinedButton.icon(
        onPressed: () async {
          final point = await showDialog<LatLng>(
            context: context,
            builder: (_) => const _SavedPlaceMapPicker(),
          );
          if (point != null && mounted) {
            lat.text = point.latitude.toStringAsFixed(6);
            lng.text = point.longitude.toStringAsFixed(6);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('ম্যাপ থেকে লোকেশন নেওয়া হয়েছে')),
            );
          }
        },
        icon: const Icon(Icons.map_outlined),
        label: const Text('ম্যাপ থেকে লোকেশন নির্বাচন করুন'),
      ),
      Row(children: [
        Expanded(child: TextField(controller: lat, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: const InputDecoration(labelText: 'Latitude'))),
        const SizedBox(width: 12),
        Expanded(child: TextField(controller: lng, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: const InputDecoration(labelText: 'Longitude'))),
      ]),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: saving ? null : addPlace, icon: const Icon(Icons.bookmark_add_outlined), label: Text(saving ? 'সংরক্ষণ হচ্ছে…' : 'ঠিকানা সংরক্ষণ করুন')),
      const Divider(height: 32),
      const Text('আপনার সংরক্ষিত ঠিকানা', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      FutureBuilder<List<dynamic>>(future: places, builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
        if (snapshot.hasError) return const Text('ঠিকানা লোড করা যায়নি।');
        final rows = snapshot.data ?? [];
        if (rows.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Text('এখনো কোনো ঠিকানা সংরক্ষণ করা হয়নি।'));
        return Column(children: rows.map((row) => Card(child: ListTile(
          leading: const Icon(Icons.place_outlined),
          title: Text((row['label'] ?? 'ঠিকানা').toString()),
          subtitle: Text((row['address'] ?? '').toString()),
          trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async {
            try { await RideApi.deleteSavedPlace(row['id'].toString()); setState(() => places = RideApi.mySavedPlaces()); }
            catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('মুছতে সমস্যা হয়েছে: $e'))); }
          }),
        ))).toList());
      }),
    ]),
  );
}

class _AccountItem extends StatelessWidget {
  const _AccountItem({required this.icon, required this.title, this.onTap});
  final IconData icon; final String title; final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => ListTile(leading: Icon(icon, color: const Color(0xFF66717B)), title: Text(title), trailing: const Icon(Icons.chevron_right), onTap: onTap);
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


class _SavedPlaceMapPicker extends StatefulWidget {
  const _SavedPlaceMapPicker();
  @override
  State<_SavedPlaceMapPicker> createState() => _SavedPlaceMapPickerState();
}

class _SavedPlaceMapPickerState extends State<_SavedPlaceMapPicker> {
  static const LatLng _dhaka = LatLng(23.8103, 90.4125);
  LatLng? selected;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('ম্যাপ থেকে ঠিকানা নির্বাচন'),
    content: SizedBox(
      width: 420,
      height: 420,
      child: Column(children: [
        const Text('ম্যাপে ট্যাপ করে সঠিক Pickup/ঠিকানার অবস্থান নির্বাচন করুন।'),
        const SizedBox(height: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _dhaka,
                initialZoom: 12,
                onTap: (_, point) => setState(() => selected = point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.ridebd.ride_bd',
                ),
                if (selected != null)
                  MarkerLayer(markers: [
                    Marker(
                      point: selected!,
                      width: 44,
                      height: 44,
                      child: const Icon(Icons.location_pin, color: Color(0xFFE53935), size: 42),
                    ),
                  ]),
                const RichAttributionWidget(
                  attributions: [TextSourceAttribution('© OpenStreetMap contributors')],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(selected == null
          ? 'এখনো কোনো লোকেশন নির্বাচন করা হয়নি'
          : 'Lat: ${selected!.latitude.toStringAsFixed(6)}, Lng: ${selected!.longitude.toStringAsFixed(6)}'),
      ]),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('বাতিল')),
      FilledButton(
        onPressed: selected == null ? null : () => Navigator.pop(context, selected),
        child: const Text('এই লোকেশন নিন'),
      ),
    ],
  );
}
