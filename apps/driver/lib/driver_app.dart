import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:ridebd_core/ridebd_core.dart';

class DriverApp extends StatelessWidget {
  const DriverApp({super.key, this.startupError});
  final Object? startupError;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'Ride BD সম্মানিত ড্রাইভার',
    theme: RideBdCore.theme(accent: const Color(0xFF16A477)),
    home: startupError == null ? const RideBdAuthGate(requiredRole: 'rider', child: DriverHome()) : Scaffold(body: Center(child: Text('Configuration error: $startupError'))),
  );
}
class DriverHome extends StatefulWidget { const DriverHome({super.key}); @override State<DriverHome> createState() => _DriverHomeState(); }
class _DriverHomeState extends State<DriverHome> {
  bool online = false, loading = false;
  String status = 'অফলাইনে আছেন';
  List<Map<String,dynamic>> rides = [];
  String? activeRideId;
  Timer? _gpsTimer;
  Timer? _rideRefreshTimer;
  bool _locationUpdating = false;

  void _startForegroundTracking() {
    _stopForegroundTracking();
    _gpsTimer = Timer.periodic(const Duration(seconds: 30), (_) => _updateLocation());
    _rideRefreshTimer = Timer.periodic(const Duration(seconds: 15), (_) => loadRides());
  }

  void _stopForegroundTracking() {
    _gpsTimer?.cancel();
    _gpsTimer = null;
    _rideRefreshTimer?.cancel();
    _rideRefreshTimer = null;
  }

  Future<void> _updateLocation() async {
    if (!online || _locationUpdating) return;
    _locationUpdating = true;
    try {
      final p = await Geolocator.getCurrentPosition();
      await RideBdCore.db.rpc('rbd_update_rider_location', params: {
        'p_lat': p.latitude, 'p_lng': p.longitude,
      });
    } catch (e) {
      if (mounted) setState(() => status = 'GPS আপডেট হয়নি: $e');
    } finally {
      _locationUpdating = false;
    }
  }
  Future<void> toggleOnline(bool value) async {
    setState(() => loading = true);
    try {
      final user = RideBdCore.db.auth.currentUser;
      if (user == null) throw Exception('প্রথমে লগইন করুন');
      Position? p;
      if (value) {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) throw Exception('GPS permission প্রয়োজন');
        p = await Geolocator.getCurrentPosition();
      }
      if (value) {
        await RideBdCore.db.rpc('rbd_update_rider_location', params: {
          'p_lat': p!.latitude, 'p_lng': p.longitude,
        });
      }
      await RideBdCore.db.rpc('rbd_set_rider_online', params: {'p_online': value});
      setState(() { online = value; status = value ? 'আপনি এখন রাইড নিতে প্রস্তুত' : 'অফলাইনে আছেন'; });
      if (value) {
        _startForegroundTracking();
      } else {
        _stopForegroundTracking();
        if (mounted) setState(() => rides = []);
      }
      await loadRides();
    } catch (e) { setState(() => status = e.toString()); }
    finally { if (mounted) setState(() => loading = false); }
  }
  Future<void> loadRides() async {
    try {
      final rows = await RideBdCore.db.rpc('rbd_rider_available_rides');
      if (mounted) setState(() => rides = List<Map<String,dynamic>>.from(rows));
    } catch (_) {}
  }
  Future<void> accept(String id) async {
    try {
      await RideBdCore.db.rpc('rbd_accept_ride', params: {'p_ride_id': id});
      setState(() { activeRideId = id; status = 'রাইড গ্রহণ করা হয়েছে'; });
      await loadRides();
    } catch (e) { setState(() => status = 'রাইড গ্রহণ হয়নি: $e'); }
  }
  @override
  void initState() { super.initState(); loadRides(); }

  @override
  void dispose() {
    _stopForegroundTracking();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const RideBdHeader(title:'Ride BD', subtitle:'সম্মানিত ড্রাইভার', icon: Icons.directions_car)),
    body: RefreshIndicator(onRefresh: loadRides, child: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors:[Color(0xFF087E61),Color(0xFF26B88A)]), borderRadius: BorderRadius.circular(24)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        const Text('আপনার আয়, আপনার নিয়ন্ত্রণে', style: TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w800)),
        const SizedBox(height:8), Text(status,style:const TextStyle(color:Colors.white)),
        SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Online / Offline',style:TextStyle(color:Colors.white)),value:online,onChanged:loading?null:toggleOnline,activeColor:Colors.white),
      ])),
      if (activeRideId != null) ...[
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => RideBdChatScreen(rideId: activeRideId!),
          )),
          icon: const Icon(Icons.chat_bubble_outline),
          label: const Text('যাত্রীর সঙ্গে চ্যাট'),
        ),
        const SizedBox(height: 12),
      ],
      const SizedBox(height:16),
      Row(children:[const Expanded(child:Text('নতুন রাইড',style:TextStyle(fontSize:19,fontWeight:FontWeight.w800))), IconButton(onPressed:loadRides,icon:const Icon(Icons.refresh))]),
      if (rides.isEmpty) const Card(child:Padding(padding:EdgeInsets.all(22),child:Text('এখন কোনো নতুন রাইড নেই। Online থাকলে নতুন রিকোয়েস্ট দেখুন।'))),
      ...rides.map((r)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('${r['vehicle_type']} • ৳${r['estimated_fare']??'—'}',style:const TextStyle(fontWeight:FontWeight.w800)),
        const SizedBox(height:8),Text('Pickup: ${r['pickup_address']}'),Text('Destination: ${r['destination_address']}'),
        const SizedBox(height:10),FilledButton(onPressed:online?()=>accept(r['ride_id'].toString()):null,child:const Text('রাইড গ্রহণ করুন')),
      ])))),
    ])),
  );
}
