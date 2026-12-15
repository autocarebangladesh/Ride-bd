import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:ridebd_core/ridebd_core.dart';

class CustomerApp extends StatelessWidget {
  const CustomerApp({super.key, this.startupError});
  final Object? startupError;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'Ride BD – সম্মানিত যাত্রী',
    theme: RideBdCore.theme(),
    home: startupError != null ? _StartupError(error: startupError!) : const RideBdAuthGate(requiredRole: 'customer', child: CustomerHome()),
  );
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.error});
  final Object error;
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Ride BD configuration error\n$error', textAlign: TextAlign.center))));
}

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});
  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}
class _CustomerHomeState extends State<CustomerHome> {
  final pickup = TextEditingController();
  final destination = TextEditingController();
  LatLng? from, to;
  String vehicle = 'bike';
  bool busy = false;
  String? activeRideId;
  Map<String, dynamic>? rideInfo;
  Timer? _rideStatusTimer;

  String _rideStatusLabel(String? value) => switch (value) {
    'requested' => 'ড্রাইভার খোঁজা হচ্ছে',
    'accepted' => 'ড্রাইভার রাইড গ্রহণ করেছেন',
    'driver_arriving' => 'ড্রাইভার আপনার কাছে আসছেন',
    'in_progress' => 'আপনার যাত্রা চলছে',
    'completed' => 'যাত্রা সম্পন্ন',
    'cancelled' => 'রাইড বাতিল',
    _ => 'রাইডের অবস্থা যাচাই হচ্ছে',
  };

  Future<void> _refreshRideStatus() async {
    final id = activeRideId;
    if (id == null) return;
    try {
      final result = await RideBdCore.db.rpc(
        'rbd_customer_track_ride_v2',
        params: {'p_ride_id': id},
      );
      final rows = result is List ? result : [result];
      if (rows.isNotEmpty && mounted) {
        setState(() => rideInfo = Map<String, dynamic>.from(rows.first as Map));
      }
    } catch (e) {
      if (mounted) setState(() => message = 'রাইডের অবস্থা পাওয়া যায়নি: $e');
    }
  }

  Future<void> _cancelRide() async {
    final id = activeRideId;
    if (id == null || rideInfo?['status'] != 'requested') return;
    try {
      await RideBdCore.db.rpc('rbd_cancel_ride', params: {'p_ride_id': id});
      try {
        await RideBdCore.db.functions.invoke('notify-ride-event', body: {
          'ride_id': id, 'event': 'cancelled',
        });
      } catch (_) {}
      await _refreshRideStatus();
    } catch (e) {
      if (mounted) setState(() => message = 'রাইড বাতিল হয়নি: $e');
    }
  }
  String message = 'ম্যাপে ট্যাপ করে Pickup ও Destination নির্বাচন করুন';
  static const dhaka = LatLng(23.7806, 90.4070);

  Future<void> locate() async {
    setState(() => busy = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) throw Exception('Location permission প্রয়োজন');
      final p = await Geolocator.getCurrentPosition();
      setState(() { from = LatLng(p.latitude, p.longitude); pickup.text = 'আমার বর্তমান অবস্থান'; message = 'Pickup GPS থেকে নেওয়া হয়েছে'; });
    } catch (e) { setState(() => message = e.toString()); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> requestRide() async {
    if (from == null || to == null || pickup.text.trim().isEmpty || destination.text.trim().isEmpty) {
      setState(() => message = 'Pickup ও Destination দুটোই ম্যাপে নির্বাচন করুন'); return;
    }
    setState(() { busy = true; message = 'রাইড খোঁজা হচ্ছে...'; });
    try {
      final result = await RideBdCore.db.functions.invoke('create-ride', body: {
        'vehicle_type': vehicle, 'pickup_address': pickup.text.trim(), 'destination_address': destination.text.trim(),
        'pickup_lat': from!.latitude, 'pickup_lng': from!.longitude,
        'destination_lat': to!.latitude, 'destination_lng': to!.longitude,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      if (result.status < 200 || result.status >= 300 || data['error'] != null) throw Exception(data['error'] ?? 'Booking failed');
      setState(() {
        activeRideId = data['ride_id']?.toString();
        message = 'রাইড রিকোয়েস্ট পাঠানো হয়েছে • ৳${data['estimated_fare']}';
      });
      if (activeRideId != null) {
        _rideStatusTimer?.cancel();
        await _refreshRideStatus();
        _rideStatusTimer = Timer.periodic(const Duration(seconds: 8), (_) => _refreshRideStatus());
      }
      setState(() {
        message = 'রাইড রিকোয়েস্ট পাঠানো হয়েছে • ৳${data['estimated_fare']}';
      });
    } catch (e) { setState(() => message = 'বুকিং হয়নি: $e'); }
    finally { if (mounted) setState(() => busy = false); }
  }

  @override
  void dispose() { _rideStatusTimer?.cancel(); pickup.dispose(); destination.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const RideBdHeader(title: 'Ride BD', subtitle: 'সম্মানিত যাত্রী')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF39217F), Color(0xFF287DEB)]), borderRadius: BorderRadius.circular(26)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('আপনার যাত্রা শুরু হোক', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
        SizedBox(height: 6), Text('নিরাপদ • সহজ • নির্ভরযোগ্য', style: TextStyle(color: Colors.white70)),
      ])),
      const SizedBox(height: 16),
      Card(clipBehavior: Clip.antiAlias, child: SizedBox(height: 280, child: FlutterMap(
        options: MapOptions(initialCenter: dhaka, initialZoom: 12, onTap: (_, point) => setState(() {
          if (from == null || (from != null && to != null)) { from = point; to = null; pickup.text = 'নির্বাচিত Pickup'; destination.clear(); }
          else { to = point; destination.text = 'নির্বাচিত Destination'; }
          message = to == null ? 'এবার Destination নির্বাচন করুন' : 'দুইটি স্থান নির্বাচন সম্পন্ন';
        })),
        children: [
          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.ridebd.ride_bd'),
          MarkerLayer(markers: [
            if (from != null) Marker(point: from!, width: 34, height: 34, child: const Icon(Icons.trip_origin, color: Colors.green, size: 30)),
            if (to != null) Marker(point: to!, width: 34, height: 34, child: const Icon(Icons.location_on, color: Colors.red, size: 34)),
            if (rideInfo?['rider_lat'] is num && rideInfo?['rider_lng'] is num)
              Marker(
                point: LatLng(
                  (rideInfo!['rider_lat'] as num).toDouble(),
                  (rideInfo!['rider_lng'] as num).toDouble(),
                ),
                width: 42,
                height: 42,
                child: const Icon(Icons.two_wheeler, color: Color(0xFF1769D2), size: 34),
              ),
          ]),
        ],
      ))),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: busy ? null : locate, icon: const Icon(Icons.my_location), label: const Text('বর্তমান অবস্থান নিন')),
      const SizedBox(height: 10),
      TextField(controller: pickup, readOnly: true, decoration: const InputDecoration(labelText: 'Pickup location', prefixIcon: Icon(Icons.trip_origin, color: Colors.green))),
      const SizedBox(height: 10),
      TextField(controller: destination, readOnly: true, decoration: const InputDecoration(labelText: 'Destination', prefixIcon: Icon(Icons.location_on, color: Colors.red))),
      const SizedBox(height: 16),
      const Text('গাড়ি নির্বাচন করুন', style: TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      SegmentedButton<String>(segments: const [
        ButtonSegment(value: 'bike', label: Text('Bike'), icon: Icon(Icons.two_wheeler)),
        ButtonSegment(value: 'car', label: Text('Car'), icon: Icon(Icons.directions_car)),
        ButtonSegment(value: 'cng', label: Text('CNG'), icon: Icon(Icons.local_taxi)),
      ], selected: {vehicle}, onSelectionChanged: (v) => setState(() => vehicle = v.first)),
      const SizedBox(height: 12),
      const ListTile(leading: Icon(Icons.payments_outlined), title: Text('Payment'), subtitle: Text('Cash only')),
      FilledButton(onPressed: busy ? null : requestRide, child: Text(busy ? 'অপেক্ষা করুন...' : 'রাইড বুক করুন')),
      if (activeRideId != null) ...[
        const SizedBox(height: 10),
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('আপনার বর্তমান রাইড', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(_rideStatusLabel(rideInfo?['status']?.toString()),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            if (rideInfo?['rider_name'] != null) Text('ড্রাইভার: ${rideInfo!['rider_name']}'),
            if (rideInfo?['estimated_fare'] != null) Text('ভাড়া: ৳${rideInfo!['estimated_fare']}'),
            if (rideInfo?['rider_last_seen'] != null) Text('GPS আপডেট: ${rideInfo!['rider_last_seen']}'),
            if (['accepted', 'driver_arriving', 'in_progress'].contains(rideInfo?['status']))
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => RideBdChatScreen(rideId: activeRideId!),
                )),
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('ড্রাইভারের সঙ্গে চ্যাট / কল'),
              ),
            if (rideInfo?['status'] == 'requested')
              TextButton.icon(onPressed: _cancelRide, icon: const Icon(Icons.cancel_outlined), label: const Text('রাইড বাতিল করুন')),
          ]),
        )),
      ],
      const SizedBox(height: 8), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF555B70))),
    ]),
  );
}
