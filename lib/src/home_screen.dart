import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'ride_api.dart';

class RideHomeScreen extends StatefulWidget {
  const RideHomeScreen({super.key});
  @override
  State<RideHomeScreen> createState() => _RideHomeScreenState();
}

class _RideHomeScreenState extends State<RideHomeScreen> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final pages = const [CustomerBookingPanel(), RiderPanel(), AdminPanel()];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride BD'),
        actions: [IconButton(
          tooltip: 'লগআউট',
          onPressed: () => Supabase.instance.client.auth.signOut(),
          icon: const Icon(Icons.logout),
        )],
      ),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.directions_car), label: 'Customer'),
          NavigationDestination(icon: Icon(Icons.two_wheeler), label: 'Rider'),
          NavigationDestination(icon: Icon(Icons.admin_panel_settings), label: 'Admin'),
        ],
      ),
    );
  }
}

class CustomerBookingPanel extends StatefulWidget {
  const CustomerBookingPanel({super.key});
  @override
  State<CustomerBookingPanel> createState() => _CustomerBookingPanelState();
}

class _CustomerBookingPanelState extends State<CustomerBookingPanel> {
  final pickup = TextEditingController();
  final destination = TextEditingController();
  final pLat = TextEditingController();
  final pLng = TextEditingController();
  final dLat = TextEditingController();
  final dLng = TextEditingController();
  String vehicle = 'bike';
  bool loading = false;
  String result = '';
  bool locating = false;

  Future<void> useCurrentLocation() async {
    setState(() { locating = true; result = ''; });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('ফোনের Location/GPS চালু করুন।');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) throw Exception('Location permission দেওয়া হয়নি।');
      if (permission == LocationPermission.deniedForever) throw Exception('Phone Settings থেকে Ride BD-এর Location permission চালু করুন।');
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (mounted) {
        setState(() {
          pLat.text = position.latitude.toStringAsFixed(7);
          pLng.text = position.longitude.toStringAsFixed(7);
          result = 'Pickup GPS নেওয়া হয়েছে। Pickup ঠিকানাটি লিখে দিন।';
        });
      }
    } catch (e) {
      if (mounted) setState(() => result = 'GPS পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  void dispose() {
    pickup.dispose(); destination.dispose(); pLat.dispose(); pLng.dispose(); dLat.dispose(); dLng.dispose();
    super.dispose();
  }

  Future<void> book() async {
    if (pickup.text.trim().isEmpty || destination.text.trim().isEmpty) {
      setState(() => result = 'Pickup এবং Destination ঠিকানা লিখুন।');
      return;
    }

    double? coordinate(TextEditingController controller, String label,
        double minimum, double maximum) {
      final value = double.tryParse(controller.text.trim());
      if (value == null || value < minimum || value > maximum) {
        setState(() => result = '$label সঠিকভাবে লিখুন।');
        return null;
      }
      return value;
    }

    final pickupLatitude = coordinate(pLat, 'Pickup Latitude', -90, 90);
    if (pickupLatitude == null) return;
    final pickupLongitude = coordinate(pLng, 'Pickup Longitude', -180, 180);
    if (pickupLongitude == null) return;
    final destinationLatitude = coordinate(dLat, 'Destination Latitude', -90, 90);
    if (destinationLatitude == null) return;
    final destinationLongitude = coordinate(dLng, 'Destination Longitude', -180, 180);
    if (destinationLongitude == null) return;

    setState(() { loading = true; result = ''; });
    try {
      final id = await RideApi.createRide(
        vehicleType: vehicle,
        pickup: pickup.text.trim(),
        destination: destination.text.trim(),
        pickupLat: pickupLatitude,
        pickupLng: pickupLongitude,
        destinationLat: destinationLatitude,
        destinationLng: destinationLongitude,
      );
      if (mounted) setState(() => result = 'বুকিং অনুরোধ তৈরি হয়েছে। Ride ID: $id');
    } catch (e) {
      if (mounted) setState(() => result = 'বুকিং হয়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget field(String label, TextEditingController c, {TextInputType type = TextInputType.text}) =>
      Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(
        controller: c, keyboardType: type,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ));

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Text('যাত্রা বুকিং', style: Theme.of(context).textTheme.headlineSmall),
    const SizedBox(height: 12),
    SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'bike', label: Text('Bike'), icon: Icon(Icons.two_wheeler)),
        ButtonSegment(value: 'car', label: Text('Car'), icon: Icon(Icons.directions_car)),
      ],
      selected: {vehicle},
      onSelectionChanged: (v) => setState(() => vehicle = v.first),
    ),
    const SizedBox(height: 14),
    field('Pickup ঠিকানা', pickup),
    field('Destination ঠিকানা', destination),
    const Text('Pickup GPS', style: TextStyle(fontWeight: FontWeight.bold)),
    OutlinedButton.icon(
      onPressed: locating ? null : useCurrentLocation,
      icon: const Icon(Icons.my_location),
      label: Text(locating ? 'GPS নেওয়া হচ্ছে...' : 'আমার বর্তমান Pickup Location নিন'),
    ),
    field('Pickup Latitude', pLat, type: TextInputType.number),
    field('Pickup Longitude', pLng, type: TextInputType.number),
    field('Destination Latitude', dLat, type: TextInputType.number),
    field('Destination Longitude', dLng, type: TextInputType.number),
    const ListTile(leading: Icon(Icons.payments), title: Text('Payment: Cash only')),
    FilledButton(onPressed: loading ? null : book, child: Text(loading ? 'অপেক্ষা করুন...' : 'বুকিং অনুরোধ পাঠান')),
    if (result.isNotEmpty) SelectableText(result),
    const SizedBox(height: 12),
    const Text('নোট: Pickup GPS ফোন থেকে নেওয়া যায়। Destination GPS এখনো ম্যানুয়ালি দিতে হবে। Google Maps route, background GPS ও road-distance fare এখনো যুক্ত হয়নি। Backend বর্তমানে straight-line distance দিয়ে আনুমানিক ভাড়া হিসাব করে।'),
  ]);
}

class RiderPanel extends StatefulWidget {
  const RiderPanel({super.key});
  @override
  State<RiderPanel> createState() => _RiderPanelState();
}

class _RiderPanelState extends State<RiderPanel> {
  final rideId = TextEditingController();
  final commissionAmount = TextEditingController();
  final commissionReference = TextEditingController();
  String commissionMethod = 'cash';
  bool online = false;
  bool loading = false;
  String message = '';
  dynamic summary;

  @override
  void dispose() { rideId.dispose(); commissionAmount.dispose(); commissionReference.dispose(); super.dispose(); }

  Future<void> runAction(Future<void> Function() action, String success) async {
    setState(() { loading = true; message = ''; });
    try {
      await action();
      if (mounted) setState(() => message = success);
    } catch (e) {
      if (mounted) setState(() => message = 'কাজ হয়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> loadSummary() async {
    try {
      final data = await RideApi.commissionSummary();
      if (mounted) setState(() => summary = data);
    } catch (e) {
      if (mounted) setState(() => message = 'কমিশন দেখা যায়নি: $e');
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Text('Rider Dashboard', style: Theme.of(context).textTheme.headlineSmall),
    SwitchListTile(
      title: Text(online ? 'Online' : 'Offline'),
      subtitle: const Text('Approved rider account ও approved vehicle প্রয়োজন'),
      value: online,
      onChanged: loading ? null : (v) => runAction(() async {
        await RideApi.setRiderOnline(v);
        if (mounted) setState(() => online = v);
      }, v ? 'আপনি Online হয়েছেন' : 'আপনি Offline হয়েছেন'),
    ),
    const Divider(),
    const Text('Ride পরিচালনা', style: TextStyle(fontWeight: FontWeight.bold)),
    TextField(controller: rideId, decoration: const InputDecoration(labelText: 'Ride ID', border: OutlineInputBorder())),
    const SizedBox(height: 8),
    FilledButton(onPressed: loading ? null : () => runAction(() => RideApi.acceptRide(rideId.text.trim()), 'Ride গ্রহণ করা হয়েছে'), child: const Text('Ride Accept')),
    Wrap(spacing: 8, runSpacing: 8, children: [
      OutlinedButton(onPressed: loading ? null : () => runAction(() => RideApi.updateRideStatus(rideId.text.trim(), 'driver_arriving'), 'Driver arriving status আপডেট হয়েছে'), child: const Text('যাত্রীর কাছে যাচ্ছি')),
      OutlinedButton(onPressed: loading ? null : () => runAction(() => RideApi.updateRideStatus(rideId.text.trim(), 'in_progress'), 'Ride শুরু হয়েছে'), child: const Text('Ride শুরু')),
      OutlinedButton(onPressed: loading ? null : () => runAction(() => RideApi.updateRideStatus(rideId.text.trim(), 'completed'), 'Ride সম্পন্ন হয়েছে'), child: const Text('Ride Complete')),
    ]),
    const Divider(),
    const Text('Commission Summary', style: TextStyle(fontWeight: FontWeight.bold)),
    OutlinedButton(onPressed: loadSummary, child: const Text('আমার কমিশন দেখুন')),
    if (summary != null) SelectableText(summary.toString()),
    const SizedBox(height: 12),
    const Text('কমিশন জমা দেওয়ার অনুরোধ', style: TextStyle(fontWeight: FontWeight.bold)),
    TextField(controller: commissionAmount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'টাকার পরিমাণ', border: OutlineInputBorder())),
    const SizedBox(height: 8),
    DropdownButtonFormField<String>(value: commissionMethod, decoration: const InputDecoration(labelText: 'জমার মাধ্যম', border: OutlineInputBorder()), items: const [DropdownMenuItem(value: 'cash', child: Text('Cash')), DropdownMenuItem(value: 'bank', child: Text('Bank')), DropdownMenuItem(value: 'mobile_banking', child: Text('Mobile Banking'))], onChanged: (v) { if (v != null) setState(() => commissionMethod = v); }),
    const SizedBox(height: 8),
    TextField(controller: commissionReference, decoration: const InputDecoration(labelText: 'Transaction reference (ঐচ্ছিক)', border: OutlineInputBorder())),
    const SizedBox(height: 8),
    OutlinedButton(onPressed: loading ? null : () async {
      setState(() { loading = true; message = ''; });
      try {
        final amountValue = double.parse(commissionAmount.text.trim());
        final id = await RideApi.submitCommission(amount: amountValue, method: commissionMethod, reference: commissionReference.text.trim().isEmpty ? null : commissionReference.text.trim());
        if (mounted) setState(() => message = 'কমিশন জমার অনুরোধ পাঠানো হয়েছে: $id');
      } catch (e) { if (mounted) setState(() => message = 'অনুরোধ পাঠানো যায়নি: $e'); }
      finally { if (mounted) setState(() => loading = false); }
    }, child: const Text('কমিশন জমার অনুরোধ পাঠান')),
    if (message.isNotEmpty) SelectableText(message),
    const Text('নোট: কমিশন জমার অনুরোধ যুক্ত হয়েছে। GPS/background location ও ride request auto-list এখনো যুক্ত হয়নি।'),
  ]);
}

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});
  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  dynamic summary;
  String message = '';
  bool loading = false;

  Future<void> load() async {
    setState(() { loading = true; message = ''; });
    try {
      final data = await RideApi.adminSummary();
      if (mounted) setState(() => summary = data);
    } catch (e) {
      if (mounted) setState(() => message = 'Admin তথ্য পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Text('Admin Dashboard', style: Theme.of(context).textTheme.headlineSmall),
    const Text('শুধু Admin role অনুমোদিত হলে backend এই তথ্য দেবে।'),
    const SizedBox(height: 12),
    FilledButton(onPressed: loading ? null : load, child: Text(loading ? 'লোড হচ্ছে...' : 'Dashboard Summary')),
    if (summary != null) SelectableText(summary.toString()),
    if (message.isNotEmpty) SelectableText(message),
    const Text('নোট: Rider/vehicle/document approval, fare controls, commission remittance review ও user management-এর পূর্ণ UI এখনো বাকি।'),
  ]);
}
