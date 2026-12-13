import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_android/geolocator_android.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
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
  static const LatLng _dhaka = LatLng(23.8103, 90.4125);
  final pickup = TextEditingController();
  final destination = TextEditingController();
  final mapController = MapController();
  LatLng? pickupPoint;
  LatLng? destinationPoint;
  String vehicle = 'bike';
  bool selectingPickup = true;
  bool loading = false;
  bool locating = false;
  String result = '';
  List<LatLng> routePoints = [];
  double? routeKm;
  int? routeMinutes;
  bool resolvingAddress = false;
  bool loadingRoute = false;
  Map<String, dynamic> fareSettings = {};
  final trackingRideId = TextEditingController();
  Map<String, dynamic>? trackedRide;
  LatLng? riderPoint;
  Timer? trackingTimer;
  Timer? placeSearchTimer;
  String? activePlaceField;
  bool searchingPlaces = false;
  List<Map<String, dynamic>> pickupSuggestions = [];
  List<Map<String, dynamic>> destinationSuggestions = [];
  List<dynamic> customerHistory = [];
  bool loadingHistory = false;
  List<dynamic> customerNotifications = [];
  bool loadingNotifications = false;
  final supportSubject = TextEditingController();
  final supportMessage = TextEditingController();
  List<dynamic> supportTickets = [];
  bool loadingSupport = false;
  bool sendingSupport = false;
  final profileName = TextEditingController();
  final profilePhone = TextEditingController();
  bool loadingProfile = false;
  bool savingProfile = false;

  // Fast local Dhaka area suggestions appear from the first typed character.
  static const List<Map<String, dynamic>> _dhakaAreas = [
    {'name': 'Abdullahpur', 'display_name': 'Abdullahpur, Bangladesh', 'lat': '23.8895', 'lon': '90.3980'},
    {'name': 'Adabor', 'display_name': 'Adabor, Bangladesh', 'lat': '23.7780', 'lon': '90.3580'},
    {'name': 'Agargaon', 'display_name': 'Agargaon, Bangladesh', 'lat': '23.7770', 'lon': '90.3790'},
    {'name': 'Airport', 'display_name': 'Airport, Bangladesh', 'lat': '23.8510', 'lon': '90.4080'},
    {'name': 'Aftabnagar', 'display_name': 'Aftabnagar, Bangladesh', 'lat': '23.7660', 'lon': '90.4340'},
    {'name': 'Azimpur', 'display_name': 'Azimpur, Bangladesh', 'lat': '23.7270', 'lon': '90.3850'},
    {'name': 'Badda', 'display_name': 'Badda, Bangladesh', 'lat': '23.7806', 'lon': '90.4260'},
    {'name': 'Banani', 'display_name': 'Banani, Bangladesh', 'lat': '23.7937', 'lon': '90.4066'},
    {'name': 'Banglamotor', 'display_name': 'Banglamotor, Bangladesh', 'lat': '23.7500', 'lon': '90.3980'},
    {'name': 'Bashundhara', 'display_name': 'Bashundhara, Bangladesh', 'lat': '23.8190', 'lon': '90.4500'},
    {'name': 'Bijoy Sarani', 'display_name': 'Bijoy Sarani, Bangladesh', 'lat': '23.7650', 'lon': '90.3900'},
    {'name': 'Cantonment', 'display_name': 'Cantonment, Bangladesh', 'lat': '23.8220', 'lon': '90.3990'},
    {'name': 'Dhanmondi', 'display_name': 'Dhanmondi, Bangladesh', 'lat': '23.7461', 'lon': '90.3742'},
    {'name': 'Demra', 'display_name': 'Demra, Bangladesh', 'lat': '23.7220', 'lon': '90.4760'},
    {'name': 'Dhaka University', 'display_name': 'Dhaka University, Bangladesh', 'lat': '23.7340', 'lon': '90.3920'},
    {'name': 'Farmgate', 'display_name': 'Farmgate, Bangladesh', 'lat': '23.7578', 'lon': '90.3890'},
    {'name': 'Gulistan', 'display_name': 'Gulistan, Bangladesh', 'lat': '23.7280', 'lon': '90.4110'},
    {'name': 'Gulshan', 'display_name': 'Gulshan, Bangladesh', 'lat': '23.7925', 'lon': '90.4078'},
    {'name': 'Hatirjheel', 'display_name': 'Hatirjheel, Bangladesh', 'lat': '23.7500', 'lon': '90.4070'},
    {'name': 'Jatrabari', 'display_name': 'Jatrabari, Bangladesh', 'lat': '23.7104', 'lon': '90.4350'},
    {'name': 'Kakrail', 'display_name': 'Kakrail, Bangladesh', 'lat': '23.7369', 'lon': '90.4070'},
    {'name': 'Kalabagan', 'display_name': 'Kalabagan, Bangladesh', 'lat': '23.7460', 'lon': '90.3830'},
    {'name': 'Kamrangirchar', 'display_name': 'Kamrangirchar, Bangladesh', 'lat': '23.7200', 'lon': '90.3650'},
    {'name': 'Khilgaon', 'display_name': 'Khilgaon, Bangladesh', 'lat': '23.7500', 'lon': '90.4300'},
    {'name': 'Khilkhet', 'display_name': 'Khilkhet, Bangladesh', 'lat': '23.8300', 'lon': '90.4300'},
    {'name': 'Lalbagh', 'display_name': 'Lalbagh, Bangladesh', 'lat': '23.7180', 'lon': '90.3880'},
    {'name': 'Malibagh', 'display_name': 'Malibagh, Bangladesh', 'lat': '23.7500', 'lon': '90.4140'},
    {'name': 'Maniknagar', 'display_name': 'Maniknagar, Bangladesh', 'lat': '23.7200', 'lon': '90.4250'},
    {'name': 'Manda', 'display_name': 'Manda, Bangladesh', 'lat': '23.7180', 'lon': '90.4350'},
    {'name': 'Mirpur', 'display_name': 'Mirpur, Bangladesh', 'lat': '23.8041', 'lon': '90.3667'},
    {'name': 'Mirpur 1', 'display_name': 'Mirpur 1, Bangladesh', 'lat': '23.7956', 'lon': '90.3537'},
    {'name': 'Mirpur 2', 'display_name': 'Mirpur 2, Bangladesh', 'lat': '23.8000', 'lon': '90.3600'},
    {'name': 'Mirpur 10', 'display_name': 'Mirpur 10, Bangladesh', 'lat': '23.8069', 'lon': '90.3687'},
    {'name': 'Mirpur 11', 'display_name': 'Mirpur 11, Bangladesh', 'lat': '23.8170', 'lon': '90.3650'},
    {'name': 'Mirpur 12', 'display_name': 'Mirpur 12, Bangladesh', 'lat': '23.8230', 'lon': '90.3650'},
    {'name': 'Mohakhali', 'display_name': 'Mohakhali, Bangladesh', 'lat': '23.7808', 'lon': '90.4125'},
    {'name': 'Mohammadpur', 'display_name': 'Mohammadpur, Bangladesh', 'lat': '23.7663', 'lon': '90.3587'},
    {'name': 'Moghbazar', 'display_name': 'Moghbazar, Bangladesh', 'lat': '23.7500', 'lon': '90.4030'},
    {'name': 'Motijheel', 'display_name': 'Motijheel, Bangladesh', 'lat': '23.7330', 'lon': '90.4172'},
    {'name': 'Mugda', 'display_name': 'Mugda, Bangladesh', 'lat': '23.7257', 'lon': '90.4314'},
    {'name': 'Nikunja', 'display_name': 'Nikunja, Bangladesh', 'lat': '23.8310', 'lon': '90.4200'},
    {'name': 'Pallabi', 'display_name': 'Pallabi, Bangladesh', 'lat': '23.8220', 'lon': '90.3650'},
    {'name': 'Paltan', 'display_name': 'Paltan, Bangladesh', 'lat': '23.7362', 'lon': '90.4140'},
    {'name': 'Rampura', 'display_name': 'Rampura, Bangladesh', 'lat': '23.7639', 'lon': '90.4200'},
    {'name': 'Ramna', 'display_name': 'Ramna, Bangladesh', 'lat': '23.7380', 'lon': '90.4020'},
    {'name': 'Rayer Bazar', 'display_name': 'Rayer Bazar, Bangladesh', 'lat': '23.7470', 'lon': '90.3600'},
    {'name': 'Sadarghat', 'display_name': 'Sadarghat, Bangladesh', 'lat': '23.7080', 'lon': '90.4070'},
    {'name': 'Shahbagh', 'display_name': 'Shahbagh, Bangladesh', 'lat': '23.7389', 'lon': '90.3957'},
    {'name': 'Shantinagar', 'display_name': 'Shantinagar, Bangladesh', 'lat': '23.7410', 'lon': '90.4120'},
    {'name': 'Shyamoli', 'display_name': 'Shyamoli, Bangladesh', 'lat': '23.7750', 'lon': '90.3650'},
    {'name': 'Tejgaon', 'display_name': 'Tejgaon, Bangladesh', 'lat': '23.7639', 'lon': '90.4040'},
    {'name': 'Uttara', 'display_name': 'Uttara, Bangladesh', 'lat': '23.8759', 'lon': '90.3795'},
    {'name': 'Wari', 'display_name': 'Wari, Bangladesh', 'lat': '23.7200', 'lon': '90.4120'},
    {'name': 'Bhairab', 'display_name': 'Bhairab, Bangladesh', 'lat': '24.0520', 'lon': '90.9760'},
    {'name': 'Bogura', 'display_name': 'Bogura, Bangladesh', 'lat': '24.8465', 'lon': '89.3770'},
    {'name': 'Brahmanbaria', 'display_name': 'Brahmanbaria, Bangladesh', 'lat': '23.9571', 'lon': '91.1119'},
    {'name': 'Chandpur', 'display_name': 'Chandpur, Bangladesh', 'lat': '23.2330', 'lon': '90.6630'},
    {'name': 'Chattogram', 'display_name': 'Chattogram, Bangladesh', 'lat': '22.3569', 'lon': '91.7832'},
    {'name': 'Chuadanga', 'display_name': 'Chuadanga, Bangladesh', 'lat': '23.6400', 'lon': '88.8410'},
    {'name': 'Cumilla', 'display_name': 'Cumilla, Bangladesh', 'lat': '23.4607', 'lon': '91.1809'},
    {'name': 'Cox\'s Bazar', 'display_name': 'Cox\'s Bazar, Bangladesh', 'lat': '21.4272', 'lon': '92.0058'},
    {'name': 'Dinajpur', 'display_name': 'Dinajpur, Bangladesh', 'lat': '25.6279', 'lon': '88.6332'},
    {'name': 'Faridpur', 'display_name': 'Faridpur, Bangladesh', 'lat': '23.6070', 'lon': '89.8429'},
    {'name': 'Feni', 'display_name': 'Feni, Bangladesh', 'lat': '23.0159', 'lon': '91.3976'},
    {'name': 'Gazipur', 'display_name': 'Gazipur, Bangladesh', 'lat': '23.9999', 'lon': '90.4203'},
    {'name': 'Gopalganj', 'display_name': 'Gopalganj, Bangladesh', 'lat': '23.0050', 'lon': '89.8266'},
    {'name': 'Habiganj', 'display_name': 'Habiganj, Bangladesh', 'lat': '24.3745', 'lon': '91.4155'},
    {'name': 'Jamalpur', 'display_name': 'Jamalpur, Bangladesh', 'lat': '24.9375', 'lon': '89.9378'},
    {'name': 'Jashore', 'display_name': 'Jashore, Bangladesh', 'lat': '23.1664', 'lon': '89.2081'},
    {'name': 'Jhenaidah', 'display_name': 'Jhenaidah, Bangladesh', 'lat': '23.5448', 'lon': '89.1539'},
    {'name': 'Khulna', 'display_name': 'Khulna, Bangladesh', 'lat': '22.8456', 'lon': '89.5403'},
    {'name': 'Kishoreganj', 'display_name': 'Kishoreganj, Bangladesh', 'lat': '24.4260', 'lon': '90.9821'},
    {'name': 'Kushtia', 'display_name': 'Kushtia, Bangladesh', 'lat': '23.9013', 'lon': '89.1205'},
    {'name': 'Lakshmipur', 'display_name': 'Lakshmipur, Bangladesh', 'lat': '22.9447', 'lon': '90.8282'},
    {'name': 'Madaripur', 'display_name': 'Madaripur, Bangladesh', 'lat': '23.1641', 'lon': '90.1897'},
    {'name': 'Mymensingh', 'display_name': 'Mymensingh, Bangladesh', 'lat': '24.7471', 'lon': '90.4203'},
    {'name': 'Naogaon', 'display_name': 'Naogaon, Bangladesh', 'lat': '24.7936', 'lon': '88.9318'},
    {'name': 'Narayanganj', 'display_name': 'Narayanganj, Bangladesh', 'lat': '23.6238', 'lon': '90.5000'},
    {'name': 'Narsingdi', 'display_name': 'Narsingdi, Bangladesh', 'lat': '23.9322', 'lon': '90.7151'},
    {'name': 'Natore', 'display_name': 'Natore, Bangladesh', 'lat': '24.4206', 'lon': '89.0000'},
    {'name': 'Nawabganj', 'display_name': 'Nawabganj, Bangladesh', 'lat': '24.5900', 'lon': '88.2700'},
    {'name': 'Netrokona', 'display_name': 'Netrokona, Bangladesh', 'lat': '24.8700', 'lon': '90.7270'},
    {'name': 'Noakhali', 'display_name': 'Noakhali, Bangladesh', 'lat': '22.8696', 'lon': '91.0995'},
    {'name': 'Pabna', 'display_name': 'Pabna, Bangladesh', 'lat': '24.0064', 'lon': '89.2372'},
    {'name': 'Panchagarh', 'display_name': 'Panchagarh, Bangladesh', 'lat': '26.3411', 'lon': '88.5542'},
    {'name': 'Patuakhali', 'display_name': 'Patuakhali, Bangladesh', 'lat': '22.3596', 'lon': '90.3299'},
    {'name': 'Rajshahi', 'display_name': 'Rajshahi, Bangladesh', 'lat': '24.3745', 'lon': '88.6042'},
    {'name': 'Rangamati', 'display_name': 'Rangamati, Bangladesh', 'lat': '22.7324', 'lon': '92.2985'},
    {'name': 'Rangpur', 'display_name': 'Rangpur, Bangladesh', 'lat': '25.7439', 'lon': '89.2752'},
    {'name': 'Satkhira', 'display_name': 'Satkhira, Bangladesh', 'lat': '22.7185', 'lon': '89.0705'},
    {'name': 'Sirajganj', 'display_name': 'Sirajganj, Bangladesh', 'lat': '24.4534', 'lon': '89.7007'},
    {'name': 'Sylhet', 'display_name': 'Sylhet, Bangladesh', 'lat': '24.8949', 'lon': '91.8687'},
    {'name': 'Tangail', 'display_name': 'Tangail, Bangladesh', 'lat': '24.2513', 'lon': '89.9167'},
    {'name': 'Thakurgaon', 'display_name': 'Thakurgaon, Bangladesh', 'lat': '26.0337', 'lon': '88.4617'},
  ];

  @override
  void initState() {
    super.initState();
    loadFareSettings();
    // Load recent trips and notifications automatically for returning customers.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      loadCustomerHistory();
      loadCustomerNotifications();
      loadSupportTickets();
      loadCustomerProfile();
    });
  }

  Future<void> loadFareSettings() async {
    try {
      final rows = await RideApi.publicFares();
      if (!mounted) return;
      setState(() {
        fareSettings = {
          for (final row in rows)
            (row['vehicle_type'] as String): Map<String, dynamic>.from(row as Map),
        };
      });
    } catch (_) {}
  }

  double? get estimatedFare {
    final p = pickupPoint;
    final d = destinationPoint;
    final fare = fareSettings[vehicle];
    if (p == null || d == null || fare == null || routeKm == null || routeMinutes == null) return null;
    final distanceKm = routeKm!;
    final base = (fare['base_fare'] as num).toDouble();
    final perKm = (fare['per_km'] as num).toDouble();
    final perMinute = (fare['per_minute'] as num).toDouble();
    final minutes = (routeMinutes ?? 0).toDouble();
    final minimum = (fare['minimum_fare'] as num).toDouble();
    return (base + perKm * distanceKm + perMinute * minutes).clamp(minimum, double.infinity).toDouble();
  }

  @override
  void dispose() {
    pickup.dispose();
    destination.dispose();
    trackingRideId.dispose();
    supportSubject.dispose();
    supportMessage.dispose();
    profileName.dispose();
    profilePhone.dispose();
    trackingTimer?.cancel();
    placeSearchTimer?.cancel();
    super.dispose();
  }

  void onPlaceQueryChanged(String query, bool isPickup) {
    final field = isPickup ? 'pickup' : 'destination';
    placeSearchTimer?.cancel();
    setState(() {
      activePlaceField = field;
      if (isPickup) {
        pickupPoint = null;
        pickupSuggestions = [];
      } else {
        destinationPoint = null;
        destinationSuggestions = [];
      }
      routePoints = [];
      routeKm = null;
      routeMinutes = null;
    });
    final typed = query.trim();
    if (typed.isEmpty) {
      setState(() => searchingPlaces = false);
      return;
    }
    final localMatches = _dhakaAreas.where((place) =>
      (place['name']!.toLowerCase().startsWith(typed.toLowerCase()) || place['name']!.toLowerCase().contains(typed.toLowerCase()))
    ).toList();
    setState(() {
      if (isPickup) pickupSuggestions = localMatches;
      else destinationSuggestions = localMatches;
      searchingPlaces = typed.length >= 2;
    });
    // Remote results add more locations after the instant local matches.
    if (typed.length >= 2) {
      placeSearchTimer = Timer(const Duration(milliseconds: 450), () {
        searchPlaces(typed, isPickup);
      });
    }
  }

  Future<void> searchPlaces(String query, bool isPickup) async {
    if (!mounted) return;
    setState(() => searchingPlaces = true);
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'jsonv2',
        'addressdetails': '1',
        'limit': '7',
        'countrycodes': 'bd',
      });
      final response = await http.get(uri, headers: {
        'User-Agent': 'RideBD/1.0 (Bangladesh ride booking app)',
        'Accept-Language': 'bn,en',
      }).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw Exception('স্থান খোঁজা যাচ্ছে না');
      final data = jsonDecode(response.body) as List<dynamic>;
      if (!mounted) return;
      setState(() {
        final found = data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
        final localMatches = _dhakaAreas.where((place) =>
          (place['name']!.toLowerCase().startsWith(query.toLowerCase()) || place['name']!.toLowerCase().contains(query.toLowerCase()))
        ).toList();
        final combined = <Map<String, dynamic>>[
          ...localMatches,
          ...found.where((remote) => !localMatches.any((local) =>
            local['name']!.toLowerCase() == placeTitle(remote).toLowerCase())),
        ];
        if (isPickup && activePlaceField == 'pickup' && pickup.text.trim().toLowerCase().startsWith(query.toLowerCase())) {
          pickupSuggestions = combined;
        } else if (!isPickup && activePlaceField == 'destination' && destination.text.trim().toLowerCase().startsWith(query.toLowerCase())) {
          destinationSuggestions = combined;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          if (isPickup) pickupSuggestions = [];
          else destinationSuggestions = [];
        });
      }
    } finally {
      if (mounted) setState(() => searchingPlaces = false);
    }
  }

  String placeTitle(Map<String, dynamic> place) {
    final address = place['address'];
    if (address is Map) {
      for (final key in ['amenity', 'building', 'road', 'suburb', 'neighbourhood',
        'village', 'town', 'city', 'municipality', 'county', 'state']) {
        final value = address[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
    }
    return (place['name'] as String?)?.trim().isNotEmpty == true
        ? (place['name'] as String).trim()
        : (place['display_name'] as String? ?? 'স্থান');
  }

  Widget placeSuggestionList(bool isPickup) {
    final isActive = activePlaceField == (isPickup ? 'pickup' : 'destination');
    final items = isPickup ? pickupSuggestions : destinationSuggestions;
    if (!isActive || items.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(top: 4, bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: items.map((place) => ListTile(
          dense: true,
          leading: const Icon(Icons.location_on_outlined, color: Color(0xFF087F5B)),
          title: Text(placeTitle(place), maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(place['display_name']?.toString() ?? '',
            maxLines: 2, overflow: TextOverflow.ellipsis),
          onTap: () => selectSuggestedPlace(place, isPickup),
        )).toList(),
      ),
    );
  }

  Future<void> selectSuggestedPlace(Map<String, dynamic> place, bool isPickup) async {
    final lat = double.tryParse(place['lat']?.toString() ?? '');
    final lon = double.tryParse(place['lon']?.toString() ?? '');
    if (lat == null || lon == null) return;
    final point = LatLng(lat, lon);
    final label = (place['display_name'] as String?) ?? placeTitle(place);
    placeSearchTimer?.cancel();
    setState(() {
      if (isPickup) {
        pickupPoint = point;
        pickup.text = label;
        pickupSuggestions = [];
        selectingPickup = false;
      } else {
        destinationPoint = point;
        destination.text = label;
        destinationSuggestions = [];
      }
      activePlaceField = null;
      routePoints = [];
      routeKm = null;
      routeMinutes = null;
    });
    mapController.move(point, 15);
    if (pickupPoint != null && destinationPoint != null) {
      await loadRoadRoute(pickupPoint!, destinationPoint!);
    }
  }

  Future<void> choosePoint(LatLng point) async {
    final isPickup = selectingPickup;
    setState(() {
      if (isPickup) {
        pickupPoint = point;
        pickup.text = 'ঠিকানা খোঁজা হচ্ছে...';
        result = 'Pickup স্থান নির্বাচন হয়েছে। এখন Destination নির্বাচন করুন।';
        selectingPickup = false;
      } else {
        destinationPoint = point;
        destination.text = 'ঠিকানা খোঁজা হচ্ছে...';
        result = 'Destination নির্বাচন হয়েছে।';
      }
      routePoints = [];
      routeKm = null;
      routeMinutes = null;
    });
    await resolveAddress(point, isPickup);
    if (!isPickup && pickupPoint != null && destinationPoint != null) {
      await loadRoadRoute(pickupPoint!, destinationPoint!);
    }
  }

  Future<void> resolveAddress(LatLng point, bool isPickup) async {
    if (mounted) setState(() => resolvingAddress = true);
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        'zoom': '18',
        'addressdetails': '1',
      });
      final response = await http.get(uri, headers: {
        'User-Agent': 'RideBD/1.0 (Bangladesh ride booking app)',
        'Accept-Language': 'bn,en',
      }).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw Exception('ঠিকানা পাওয়া যায়নি');
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final address = (data['display_name'] as String?)?.trim();
      if (mounted && address != null && address.isNotEmpty) {
        setState(() {
          if (isPickup) {
            if (pickupPoint == point) pickup.text = address;
          } else {
            if (destinationPoint == point) destination.text = address;
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() {
        if (isPickup && pickupPoint == point && pickup.text == 'ঠিকানা খোঁজা হচ্ছে...') {
          pickup.text = 'ম্যাপে নির্বাচিত Pickup';
        }
        if (!isPickup && destinationPoint == point && destination.text == 'ঠিকানা খোঁজা হচ্ছে...') {
          destination.text = 'ম্যাপে নির্বাচিত Destination';
        }
      });
    } finally {
      if (mounted) setState(() => resolvingAddress = false);
    }
  }

  Future<void> loadRoadRoute(LatLng from, LatLng to) async {
    setState(() => loadingRoute = true);
    try {
      final path = '/route/v1/driving/${from.longitude},${from.latitude};${to.longitude},${to.latitude}';
      final uri = Uri.https('router.project-osrm.org', path, {
        'overview': 'full',
        'geometries': 'geojson',
        'steps': 'false',
      });
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw Exception('Route পাওয়া যায়নি');
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final routes = data['routes'] as List<dynamic>;
      if (routes.isEmpty) throw Exception('Route পাওয়া যায়নি');
      final route = routes.first as Map<String, dynamic>;
      final geometry = route['geometry'] as Map<String, dynamic>;
      final coordinates = geometry['coordinates'] as List<dynamic>;
      final points = coordinates.map((item) {
        final pair = item as List<dynamic>;
        return LatLng((pair[1] as num).toDouble(), (pair[0] as num).toDouble());
      }).toList();
      if (!mounted) return;
      setState(() {
        routePoints = points;
        routeKm = (route['distance'] as num).toDouble() / 1000;
        routeMinutes = ((route['duration'] as num).toDouble() / 60).ceil();
      });
    } catch (_) {
      if (mounted) setState(() {
        routePoints = [];
        routeKm = null;
        routeMinutes = null;
      });
    } finally {
      if (mounted) setState(() => loadingRoute = false);
    }
  }

  Future<void> useCurrentLocation() async {
    setState(() { locating = true; result = ''; });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('ফোনের Location/GPS চালু করুন।');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Ride BD-এর Location permission চালু করুন।');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      final point = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() {
        pickupPoint = point;
        selectingPickup = false;
        if (pickup.text.trim().isEmpty) pickup.text = 'আমার বর্তমান অবস্থান';
        result = 'আপনার বর্তমান Pickup Location নেওয়া হয়েছে। এবার ম্যাপে Destination বাছুন।';
      });
      mapController.move(point, 15);
    } catch (e) {
      if (mounted) setState(() => result = 'Location পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> book() async {
    final p = pickupPoint;
    final d = destinationPoint;
    if (p == null || d == null) {
      setState(() => result = 'ম্যাপে Pickup ও Destination—দুইটি স্থান নির্বাচন করুন।');
      return;
    }
    if (p == d) {
      setState(() => result = 'Pickup ও Destination আলাদা জায়গা হতে হবে।');
      return;
    }
    setState(() { loading = true; result = ''; });
    try {
      final booking = await RideApi.createRide(
        vehicleType: vehicle,
        pickup: pickup.text.trim().isEmpty
            ? 'Map location (${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)})'
            : pickup.text.trim(),
        destination: destination.text.trim().isEmpty
            ? 'Map location (${d.latitude.toStringAsFixed(5)}, ${d.longitude.toStringAsFixed(5)})'
            : destination.text.trim(),
        pickupLat: p.latitude,
        pickupLng: p.longitude,
        destinationLat: d.latitude,
        destinationLng: d.longitude,
      );
      final id = booking['ride_id'].toString();
      if (mounted) {
        setState(() {
          routeKm = (booking['distance_km'] as num?)?.toDouble() ?? routeKm;
          routeMinutes = (booking['estimated_minutes'] as num?)?.toInt() ?? routeMinutes;
          result = 'বুকিং তৈরি হয়েছে। Ride ID: $id · দূরত্ব: ${booking['distance_km']} কিমি · আনুমানিক ভাড়া: ৳${booking['estimated_fare']}';
          trackingRideId.text = id;
          trackedRide = null;
          riderPoint = null;
        });
        startRideTracking();
      }
    } catch (e) {
      if (mounted) setState(() => result = 'বুকিং হয়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> refreshTrackedRide() async {
    final id = trackingRideId.text.trim();
    if (id.isEmpty) return;
    try {
      final rows = await RideApi.trackRide(id);
      if (!mounted || rows.isEmpty) return;
      final ride = Map<String, dynamic>.from(rows.first as Map);
      final lat = double.tryParse(ride['rider_lat']?.toString() ?? '');
      final lng = double.tryParse(ride['rider_lng']?.toString() ?? '');
      final point = lat != null && lng != null ? LatLng(lat, lng) : null;
      setState(() {
        trackedRide = ride;
        riderPoint = point;
      });
      if (point != null && mounted) mapController.move(point, 15);
      final status = trackedRide?['status']?.toString();
      if (status == 'completed' || status == 'cancelled') trackingTimer?.cancel();
    } catch (e) {
      if (mounted) setState(() => result = 'রাইডের অবস্থা পাওয়া যায়নি: $e');
    }
  }

  void startRideTracking() {
    trackingTimer?.cancel();
    refreshTrackedRide();
    trackingTimer = Timer.periodic(const Duration(seconds: 10), (_) => refreshTrackedRide());
  }
  
  Future<void> loadCustomerHistory() async {
    setState(() => loadingHistory = true);
    try {
      final rows = await RideApi.customerRideHistory();
      if (mounted) setState(() => customerHistory = rows);
    } catch (e) {
      if (mounted) setState(() => result = 'যাত্রার ইতিহাস পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => loadingHistory = false);
    }
  }

  Future<void> rateCompletedRide(Map ride) async {
    final rideId = ride['ride_id']?.toString();
    final riderId = ride['rider_user_id']?.toString();
    final customerId = Supabase.instance.client.auth.currentUser?.id;
    if (rideId == null || riderId == null || customerId == null) {
      setState(() => result = 'এই যাত্রার রেটিং দেওয়া যাচ্ছে না।');
      return;
    }
    final review = TextEditingController();
    var rating = 5;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('যাত্রার অভিজ্ঞতা জানান'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('ড্রাইভারকে ১ থেকে ৫ স্টার দিন'),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                children: List.generate(5, (index) => IconButton(
                  tooltip: '${index + 1} স্টার',
                  onPressed: () => setDialogState(() => rating = index + 1),
                  icon: Icon(index < rating ? Icons.star : Icons.star_border, color: Colors.amber, size: 30),
                )),
              ),
              TextField(
                controller: review,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'মতামত (ঐচ্ছিক)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('পরে')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('জমা দিন')),
          ],
        ),
      ),
    );
    if (submitted != true) {
      review.dispose();
      return;
    }
    try {
      final db = Supabase.instance.client;
      final existing = await db.from('rbd_ratings').select('id')
          .eq('ride_id', rideId).eq('customer_user_id', customerId).maybeSingle();
      if (existing != null) {
        if (mounted) setState(() => result = 'এই যাত্রার রেটিং আগেই দেওয়া হয়েছে।');
        return;
      }
      await db.from('rbd_ratings').insert({
        'ride_id': rideId,
        'customer_user_id': customerId,
        'rider_user_id': riderId,
        'rating': rating,
        'review': review.text.trim().isEmpty ? null : review.text.trim(),
      });
      if (mounted) setState(() => result = 'আপনার রেটিং সফলভাবে জমা হয়েছে। ধন্যবাদ!');
    } catch (e) {
      if (mounted) setState(() => result = 'রেটিং জমা হয়নি: $e');
    } finally {
      review.dispose();
    }
  }

  Future<void> loadCustomerProfile() async {
    if (!mounted) return;
    setState(() => loadingProfile = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;
      final row = await Supabase.instance.client.from('rbd_profiles')
          .select('full_name, phone').eq('id', userId).maybeSingle();
      if (row != null && mounted) {
        profileName.text = row['full_name']?.toString() ?? '';
        profilePhone.text = row['phone']?.toString() ?? '';
      }
    } catch (e) {
      if (mounted) setState(() => result = 'Profile লোড হয়নি: $e');
    } finally {
      if (mounted) setState(() => loadingProfile = false);
    }
  }

  Future<void> saveCustomerProfile() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final name = profileName.text.trim();
    final phone = profilePhone.text.trim();
    if (userId == null || name.isEmpty || phone.isEmpty) {
      setState(() => result = 'নাম ও ফোন নম্বর পূরণ করুন।');
      return;
    }
    final validPhone = (phone.length == 11 && phone.startsWith('01')) ||
        (phone.length == 14 && phone.startsWith('+8801')) ||
        (phone.length == 13 && phone.startsWith('8801'));
    if (!validPhone) {
      setState(() => result = 'বাংলাদেশের সঠিক মোবাইল নম্বর লিখুন।');
      return;
    }
    setState(() => savingProfile = true);
    try {
      await Supabase.instance.client.from('rbd_profiles').update({
        'full_name': name,
        'phone': phone,
      }).eq('id', userId);
      if (mounted) setState(() => result = 'আপনার Profile আপডেট হয়েছে।');
    } catch (e) {
      if (mounted) setState(() => result = 'Profile আপডেট হয়নি: $e');
    } finally {
      if (mounted) setState(() => savingProfile = false);
    }
  }

  Future<void> loadSupportTickets() async {
    if (!mounted) return;
    setState(() => loadingSupport = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;
      final rows = await Supabase.instance.client.from('rbd_support_tickets')
          .select('id, subject, message, status, admin_reply, created_at')
          .eq('user_id', userId).order('created_at', ascending: false).limit(10);
      if (mounted) setState(() => supportTickets = rows);
    } catch (e) {
      if (mounted) setState(() => result = 'Support টিকিট লোড হয়নি: $e');
    } finally {
      if (mounted) setState(() => loadingSupport = false);
    }
  }

  Future<void> submitSupportTicket() async {
    final subject = supportSubject.text.trim();
    final message = supportMessage.text.trim();
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null || subject.isEmpty || message.isEmpty) {
      setState(() => result = 'Support-এর বিষয় ও বিস্তারিত লিখুন।');
      return;
    }
    setState(() => sendingSupport = true);
    try {
      await Supabase.instance.client.from('rbd_support_tickets').insert({
        'user_id': userId,
        'subject': subject,
        'message': message,
      });
      supportSubject.clear();
      supportMessage.clear();
      await loadSupportTickets();
      if (mounted) setState(() => result = 'আপনার Support টিকিট জমা হয়েছে।');
    } catch (e) {
      if (mounted) setState(() => result = 'Support টিকিট জমা হয়নি: $e');
    } finally {
      if (mounted) setState(() => sendingSupport = false);
    }
  }

  Future<void> loadCustomerNotifications() async {
    setState(() => loadingNotifications = true);
    try {
      final rows = await RideApi.myNotifications();
      if (mounted) setState(() => customerNotifications = rows);
    } catch (e) {
      if (mounted) setState(() => result = 'Notification পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => loadingNotifications = false);
    }
  }

  Future<void> readCustomerNotification(String id) async {
    try {
      await RideApi.markNotificationRead(id);
      await loadCustomerNotifications();
    } catch (e) {
      if (mounted) setState(() => result = 'Notification update হয়নি: $e');
    }
  }

  Future<void> cancelCurrentRide() async {
    final id = trackingRideId.text.trim();
    if (id.isEmpty) {
      setState(() => result = 'প্রথমে Ride ID দিন বা বুকিং করুন।');
      return;
    }
    setState(() => loading = true);
    try {
      await RideApi.cancelRide(id);
      trackingTimer?.cancel();
      await refreshTrackedRide();
      if (mounted) setState(() => result = 'আপনার Ride বাতিল করা হয়েছে।');
    } catch (e) {
      if (mounted) setState(() => result = 'Ride বাতিল করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> sendEmergencySos() async {
    setState(() => loading = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('SOS পাঠানোর আগে ফোনের GPS চালু করুন।');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('SOS-এর জন্য Location permission প্রয়োজন।');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      final id = trackingRideId.text.trim();
      final alertId = await RideApi.sendSos(
        rideId: id.isEmpty ? null : id,
        latitude: position.latitude,
        longitude: position.longitude,
        message: 'Customer emergency alert from Ride BD',
      );
      if (mounted) setState(() => result = 'SOS Alert Admin-এর কাছে পাঠানো হয়েছে। Alert ID: $alertId');
    } catch (e) {
      if (mounted) setState(() => result = 'SOS পাঠানো যায়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String pointLabel(LatLng? point) => point == null
      ? 'এখনো নির্বাচন করা হয়নি'
      : '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[
      if (riderPoint != null)
        Marker(
          point: riderPoint!,
          width: 58,
          height: 58,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF087F5B), width: 3),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
            ),
            child: Icon(
              trackedRide?['vehicle_type']?.toString() == 'car'
                  ? Icons.directions_car_filled
                  : Icons.two_wheeler,
              color: const Color(0xFF087F5B),
              size: 30,
            ),
          ),
        ),
      if (pickupPoint != null)
        Marker(
          point: pickupPoint!,
          width: 44,
          height: 48,
          child: const Icon(Icons.location_pin, color: Colors.green, size: 42),
        ),
      if (destinationPoint != null)
        Marker(
          point: destinationPoint!,
          width: 44,
          height: 48,
          child: const Icon(Icons.location_pin, color: Colors.red, size: 42),
        ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF075B45), Color(0xFF0A9A70)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [BoxShadow(color: Color(0x22075B45), blurRadius: 16, offset: Offset(0, 7))],
          ),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Ride BD', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, letterSpacing: 1)),
              const SizedBox(height: 7),
              const Text('আপনার যাত্রা\nএখনই শুরু হোক!', style: TextStyle(color: Colors.white, fontSize: 23, height: 1.2, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Text('নিরাপদ, সহজ ও সাশ্রয়ী যাতায়াত', style: TextStyle(color: Colors.white, fontSize: 12)),
            ])),
            const SizedBox(width: 8),
            Container(width: 82, height: 82, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .15), borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.directions_car_filled_rounded, color: Colors.white, size: 48)),
          ]),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('আমার Profile', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                const SizedBox(height: 8),
                TextField(
                  controller: profileName,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'আপনার নাম', prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: profilePhone,
                  keyboardType: TextInputType.phone,
                  maxLength: 14,
                  decoration: const InputDecoration(labelText: 'মোবাইল নম্বর', prefixIcon: Icon(Icons.phone_outlined), border: OutlineInputBorder()),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: savingProfile || loadingProfile ? null : saveCustomerProfile,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(savingProfile ? 'সংরক্ষণ হচ্ছে...' : 'Profile সংরক্ষণ'),
                  ),
                ),
              ],
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: loadingNotifications ? null : loadCustomerNotifications,
          icon: const Icon(Icons.notifications_active_outlined),
          label: Text(loadingNotifications ? 'Notification লোড হচ্ছে...' : 'আমার Notification'),
        ),
        ...customerNotifications.take(5).map((item) => Card(
          child: ListTile(
            leading: Icon(item['is_read'] == true ? Icons.notifications_none : Icons.notifications_active,
              color: item['is_read'] == true ? Colors.grey : const Color(0xFF087F5B)),
            title: Text(item['title']?.toString() ?? 'Notification'),
            subtitle: Text(item['message']?.toString() ?? ''),
            trailing: item['is_read'] == true ? null : IconButton(
              tooltip: 'পড়া হয়েছে',
              icon: const Icon(Icons.done),
              onPressed: () => readCustomerNotification(item['id'].toString()),
            ),
          ),
        )),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('সাহায্য ও Support', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                const SizedBox(height: 8),
                TextField(
                  controller: supportSubject,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'সমস্যার বিষয়', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: supportMessage,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: const InputDecoration(labelText: 'বিস্তারিত লিখুন', border: OutlineInputBorder()),
                ),
                FilledButton.icon(
                  onPressed: sendingSupport ? null : submitSupportTicket,
                  icon: const Icon(Icons.support_agent),
                  label: Text(sendingSupport ? 'জমা হচ্ছে...' : 'Support Request পাঠান'),
                ),
                TextButton.icon(
                  onPressed: loadingSupport ? null : loadSupportTickets,
                  icon: const Icon(Icons.history),
                  label: Text(loadingSupport ? 'লোড হচ্ছে...' : 'আমার Support Request'),
                ),
                ...supportTickets.map((ticket) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(ticket['subject']?.toString() ?? 'Support'),
                  subtitle: Text('অবস্থা: ${ticket['status']}'
                    '${ticket['admin_reply'] == null ? '' : '\\nAdmin Reply: ${ticket['admin_reply']}'}'),
                  leading: const Icon(Icons.support_agent),
                )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('আপনার যাত্রা কোথায়?', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: const Color(0xFF123B32))),
        const SizedBox(height: 6),
        const Text('Bike বা Car বেছে নিন, তারপর ম্যাপে Pickup ও Destination নির্বাচন করুন।', style: TextStyle(color: Color(0xFF687A74))),
        const SizedBox(height: 14),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'bike', label: Text('Bike'), icon: Icon(Icons.two_wheeler)),
            ButtonSegment(value: 'car', label: Text('Car'), icon: Icon(Icons.directions_car)),
          ],
          selected: {vehicle},
          onSelectionChanged: (v) => setState(() => vehicle = v.first),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: pickup,
          onChanged: (value) => onPlaceQueryChanged(value, true),
          decoration: const InputDecoration(
            labelText: 'Pickup এলাকা/স্থান লিখুন',
            hintText: 'যেমন: মহাখালী, উত্তরা, গুলশান',
            prefixIcon: Icon(Icons.trip_origin),
            border: OutlineInputBorder(),
          ),
        ),
        if (searchingPlaces && activePlaceField == 'pickup') const LinearProgressIndicator(),
        placeSuggestionList(true),
        const SizedBox(height: 10),
        TextField(
          controller: destination,
          onChanged: (value) => onPlaceQueryChanged(value, false),
          decoration: const InputDecoration(
            labelText: 'গন্তব্যের এলাকা/স্থান লিখুন',
            hintText: 'যেমন: মিরপুর, বনানী, মতিঝিল',
            prefixIcon: Icon(Icons.place),
            border: OutlineInputBorder(),
          ),
        ),
        if (searchingPlaces && activePlaceField == 'destination') const LinearProgressIndicator(),
        placeSuggestionList(false),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: locating ? null : useCurrentLocation,
          icon: const Icon(Icons.my_location),
          label: Text(locating ? 'আপনার অবস্থান নেওয়া হচ্ছে...' : 'বর্তমান অবস্থানকে Pickup করুন'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                selected: selectingPickup,
                avatar: const Icon(Icons.trip_origin, color: Colors.green),
                label: const Text('Pickup বাছুন'),
                onSelected: (_) => setState(() => selectingPickup = true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ChoiceChip(
                selected: !selectingPickup,
                avatar: const Icon(Icons.location_on, color: Colors.red),
                label: const Text('Destination বাছুন'),
                onSelected: (_) => setState(() => selectingPickup = false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 330,
            child: FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: _dhaka,
                initialZoom: 12,
                onTap: (tapPosition, point) => choosePoint(point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.ridebd.app',
                ),
                if (routePoints.isNotEmpty) PolylineLayer(polylines: [Polyline(points: routePoints, strokeWidth: 4, color: Colors.blue)]),
                MarkerLayer(markers: markers),
                RichAttributionWidget(
                  attributions: [TextSourceAttribution('© OpenStreetMap contributors')],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text('ম্যাপে ট্যাপ করে জায়গা নির্বাচন করুন। ঠিকানা স্বয়ংক্রিয়ভাবে খোঁজা হবে। সবুজ পিন = Pickup, লাল পিন = Destination, সবুজ গাড়ি/বাইক = আপনার Rider-এর বর্তমান অবস্থান।'),
        if (resolvingAddress) const Padding(padding: EdgeInsets.only(top: 6), child: LinearProgressIndicator()),
        if (loadingRoute) const Padding(padding: EdgeInsets.only(top: 6), child: LinearProgressIndicator()),
        if (routeKm != null && routeMinutes != null)
          Card(child: ListTile(leading: const Icon(Icons.route), title: Text('আনুমানিক রাস্তার দূরত্ব: ${routeKm!.toStringAsFixed(1)} কিমি'), subtitle: Text('আনুমানিক সময়: ${routeMinutes!} মিনিট। ট্রাফিক ও বাস্তব রাস্তার কারণে পরিবর্তিত হতে পারে।'))),
        if (estimatedFare != null)
          Card(child: ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: Text('আনুমানিক ভাড়া: ৳${estimatedFare!.toStringAsFixed(0)}'),
            subtitle: const Text('রাস্তার রুট ও আনুমানিক সময় ধরে প্রাথমিক হিসাব। বুকিংয়ের সময় সার্ভার রুট-দূরত্ব দিয়ে ভাড়া নিশ্চিত করবে।'),
          )),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pickup: ${pointLabel(pickupPoint)}'),
                const SizedBox(height: 6),
                Text('Destination: ${pointLabel(destinationPoint)}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text('আপনার বুকিং ট্র্যাক করুন', style: TextStyle(fontWeight: FontWeight.bold)),
        TextField(controller: trackingRideId, decoration: const InputDecoration(labelText: 'Ride ID', border: OutlineInputBorder())),
        const SizedBox(height: 6),
        OutlinedButton.icon(onPressed: startRideTracking, icon: const Icon(Icons.gps_fixed), label: const Text('রাইডের অবস্থা দেখুন')),
        if (trackedRide != null)
          Card(child: ListTile(
            leading: Icon(
              trackedRide!['vehicle_type']?.toString() == 'car'
                  ? Icons.directions_car_filled
                  : Icons.two_wheeler,
              color: const Color(0xFF087F5B),
            ),
            title: Text('রাইডের অবস্থা: ${trackedRide!['status']}'),
            subtitle: Text(
              'ভাড়া: ৳${trackedRide!['estimated_fare'] ?? '—'}\\n'
              '${riderPoint == null ? 'Rider এখনো GPS পাঠাননি।' : 'Rider-এর অবস্থান ম্যাপে দেখানো হচ্ছে।'}',
            ),
            trailing: IconButton(
              tooltip: 'অবস্থান আপডেট',
              onPressed: refreshTrackedRide,
              icon: const Icon(Icons.refresh),
            ),
          )),
        if (trackedRide != null && trackedRide!['status'] == 'requested')
          OutlinedButton.icon(
            onPressed: loading ? null : cancelCurrentRide,
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('বুকিং বাতিল করুন'),
          ),
        if (trackedRide != null && ['accepted', 'driver_arriving', 'in_progress'].contains(trackedRide!['status']))
          FilledButton.tonalIcon(
            onPressed: loading ? null : sendEmergencySos,
            icon: const Icon(Icons.sos),
            label: const Text('জরুরি SOS পাঠান'),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: loadingHistory ? null : loadCustomerHistory,
          icon: const Icon(Icons.history),
          label: Text(loadingHistory ? 'ইতিহাস লোড হচ্ছে...' : 'আমার যাত্রার ইতিহাস'),
        ),
        ...customerHistory.take(10).map((ride) => Card(
          child: ListTile(
            leading: Icon(ride['vehicle_type'] == 'car' ? Icons.directions_car : Icons.two_wheeler),
            title: Text('${ride['pickup_address']} → ${ride['destination_address']}', maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text('Status: ${ride['ride_status']} · ৳${ride['final_fare'] ?? ride['estimated_fare'] ?? '—'}'),
            trailing: Wrap(
              spacing: 0,
              children: [
                IconButton(
                  tooltip: 'এই Ride ট্র্যাক করুন',
                  icon: const Icon(Icons.gps_fixed),
                  onPressed: () {
                    trackingRideId.text = ride['ride_id'].toString();
                    startRideTracking();
                  },
                ),
                if (ride['ride_status'] == 'completed' && ride['rider_user_id'] != null)
                  IconButton(
                    tooltip: 'ড্রাইভারকে রেটিং দিন',
                    icon: const Icon(Icons.star_rate_rounded, color: Colors.amber),
                    onPressed: () => rateCompletedRide(Map<String, dynamic>.from(ride as Map)),
                  ),
              ],
            ),
          ),
        )),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.payments_outlined),
          title: Text('পেমেন্ট: Cash'),
          subtitle: Text('ভাড়া সার্ভারের হিসাব অনুযায়ী নিশ্চিত হবে।'),
        ),
        FilledButton.icon(
          onPressed: loading ? null : book,
          icon: const Icon(Icons.local_taxi),
          label: Text(loading ? 'বুকিং পাঠানো হচ্ছে...' : 'রাইড বুক করুন'),
        ),
        if (result.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(result),
          ),
        ],
      ],
    );
  }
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
  List<dynamic> availableRides = [];
  bool loadingAvailableRides = false;
  List<dynamic> riderHistory = [];
  bool loadingRiderHistory = false;
  List<dynamic> riderNotifications = [];
  bool loadingNotifications = false;
  StreamSubscription<Position>? locationSubscription;
  Timer? rideRefreshTimer;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    locationSubscription?.cancel();
    rideRefreshTimer?.cancel();
    rideId.dispose();
    commissionAmount.dispose();
    commissionReference.dispose();
    super.dispose();
  }

  Future<void> startGpsAndMatching() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('Rider GPS permission প্রয়োজন');
      }
      if (permission != LocationPermission.always) {
        await Geolocator.openAppSettings();
        throw Exception('Background GPS চালাতে App Settings > Location থেকে “Allow all the time” দিন, তারপর আবার Online করুন।');
      }
      if (!await Geolocator.isLocationServiceEnabled()) throw Exception('ফোনের GPS চালু করুন');
      final gpsSettings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 30,
        intervalDuration: Duration(seconds: 10),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: 'Ride BD Rider GPS',
          notificationText: 'আপনি Online আছেন — Rider অবস্থান আপডেট হচ্ছে',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
      final first = await Geolocator.getCurrentPosition(locationSettings: gpsSettings);
      await RideApi.updateRiderLocation(first.latitude, first.longitude);
      await locationSubscription?.cancel();
      locationSubscription = Geolocator.getPositionStream(locationSettings: gpsSettings).listen((position) {
        RideApi.updateRiderLocation(position.latitude, position.longitude).catchError((_) {});
      });
      rideRefreshTimer?.cancel();
      await loadAvailableRides();
      rideRefreshTimer = Timer.periodic(const Duration(seconds: 10), (_) => loadAvailableRides());
    } catch (e) {
      try { await RideApi.setRiderOnline(false); } catch (_) {}
      if (mounted) setState(() {
        online = false;
        message = 'GPS/Matching চালু হয়নি, তাই আপনাকে Offline করা হয়েছে: $e';
      });
    }
  }

  Future<void> stopGpsAndMatching() async {
    await locationSubscription?.cancel();
    locationSubscription = null;
    rideRefreshTimer?.cancel();
    rideRefreshTimer = null;
  }

  Future<void> loadAvailableRides() async {
    if (loadingAvailableRides || !online) return;
    loadingAvailableRides = true;
    try {
      final rows = await RideApi.availableRides();
      if (mounted) {
        setState(() {
          availableRides = rows;
          message = rows.isEmpty ? '১৫ কিমির মধ্যে এখন কোনো নতুন রাইড নেই।' : 'কাছের ' + rows.length.toString() + 'টি রাইড পাওয়া গেছে।';
        });
      }
    } catch (e) {
      if (mounted && online) setState(() => message = 'রাইড খুঁজতে সমস্যা হয়েছে: ' + e.toString());
    } finally {
      loadingAvailableRides = false;
    }
  }

  Future<void> acceptAvailableRide(String id) async {
    await runAction(() async {
      await RideApi.acceptRide(id);
      if (mounted) setState(() => availableRides.removeWhere((r) => r['ride_id'].toString() == id));
      rideId.text = id;
      await loadAvailableRides();
    }, 'Ride গ্রহণ করা হয়েছে');
  }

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
  
  Future<void> loadRiderHistory() async {
    setState(() => loadingRiderHistory = true);
    try {
      final rows = await RideApi.riderRideHistory();
      if (mounted) setState(() => riderHistory = rows);
    } catch (e) {
      if (mounted) setState(() => message = 'Rider history পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => loadingRiderHistory = false);
    }
  }

  Future<void> loadRiderNotifications() async {
    setState(() => loadingNotifications = true);
    try {
      final rows = await RideApi.myNotifications();
      if (mounted) setState(() => riderNotifications = rows);
    } catch (e) {
      if (mounted) setState(() => message = 'Notification পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => loadingNotifications = false);
    }
  }

  Future<void> readRiderNotification(String id) async {
    try {
      await RideApi.markNotificationRead(id);
      await loadRiderNotifications();
    } catch (e) {
      if (mounted) setState(() => message = 'Notification update হয়নি: $e');
    }
  }

  Future<void> cancelAssignedRide() async {
    final id = rideId.text.trim();
    if (id.isEmpty) {
      setState(() => message = 'প্রথমে Ride ID দিন।');
      return;
    }
    await runAction(() => RideApi.cancelRide(id), 'Ride বাতিল করা হয়েছে।');
  }

  Future<void> sendRiderSos() async {
    final id = rideId.text.trim();
    setState(() => loading = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('SOS পাঠানোর আগে GPS চালু করুন।');
      }
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('SOS-এর জন্য Location permission প্রয়োজন।');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      final alertId = await RideApi.sendSos(
        rideId: id.isEmpty ? null : id,
        latitude: position.latitude,
        longitude: position.longitude,
        message: 'Rider emergency alert from Ride BD',
      );
      if (mounted) setState(() => message = 'SOS Admin-এর কাছে পাঠানো হয়েছে: $alertId');
    } catch (e) {
      if (mounted) setState(() => message = 'SOS পাঠানো যায়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF123B32), Color(0xFF087F5B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(children: [
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('RIDE BD PARTNER', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text('Rider Dashboard', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
          SizedBox(height: 4),
          Text('আপনার আয়, আপনার যাত্রা', style: TextStyle(color: Colors.white70, fontSize: 12)),
        ])),
        const Icon(Icons.two_wheeler_rounded, color: Colors.white, size: 48),
      ]),
    ),
    OutlinedButton.icon(
      onPressed: loadingNotifications ? null : loadRiderNotifications,
      icon: const Icon(Icons.notifications_active_outlined),
      label: Text(loadingNotifications ? 'Notification লোড হচ্ছে...' : 'আমার Notification'),
    ),
    ...riderNotifications.take(5).map((item) => Card(
      child: ListTile(
        leading: Icon(item['is_read'] == true ? Icons.notifications_none : Icons.notifications_active,
          color: item['is_read'] == true ? Colors.grey : const Color(0xFF087F5B)),
        title: Text(item['title']?.toString() ?? 'Notification'),
        subtitle: Text(item['message']?.toString() ?? ''),
        trailing: item['is_read'] == true ? null : IconButton(
          tooltip: 'পড়া হয়েছে',
          icon: const Icon(Icons.done),
          onPressed: () => readRiderNotification(item['id'].toString()),
        ),
      ),
    )),
    SwitchListTile(
      title: Text(online ? 'Online' : 'Offline'),
      subtitle: const Text('Approved rider account ও approved vehicle প্রয়োজন'),
      value: online,
      onChanged: loading ? null : (v) => runAction(() async {
        await RideApi.setRiderOnline(v);
        if (mounted) setState(() => online = v);
        if (v) { await startGpsAndMatching(); } else { await stopGpsAndMatching(); }
      }, v ? 'আপনি Online হয়েছেন' : 'আপনি Offline হয়েছেন'),
    ),
    const Divider(),
    Row(children: [Expanded(child: Text('কাছাকাছি রাইড (১৫ কিমির মধ্যে)', style: Theme.of(context).textTheme.titleMedium)), IconButton(onPressed: loadAvailableRides, icon: const Icon(Icons.refresh))]),
    if (availableRides.isEmpty) const Text('এখনো কোনো কাছাকাছি বুকিং নেই। Online ও GPS চালু রাখুন।'),
    ...availableRides.map((ride) => Card(child: ListTile(
      title: Text('${ride['vehicle_type']} · ৳${ride['estimated_fare']}'),
      subtitle: Text('${ride['pickup_address']} → ${ride['destination_address']}\\nPickup থেকে ${(ride['distance_km'] as num).toStringAsFixed(1)} কিমি দূরে'),
      isThreeLine: true,
      trailing: FilledButton(onPressed: loading ? null : () => acceptAvailableRide(ride['ride_id'].toString()), child: const Text('Accept')),
    ))),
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
    const SizedBox(height: 8),
    Wrap(spacing: 8, runSpacing: 8, children: [
      OutlinedButton.icon(onPressed: loading ? null : cancelAssignedRide, icon: const Icon(Icons.cancel_outlined), label: const Text('Ride বাতিল')),
      FilledButton.tonalIcon(onPressed: loading ? null : sendRiderSos, icon: const Icon(Icons.sos), label: const Text('জরুরি SOS')),
    ]),
    OutlinedButton.icon(
      onPressed: loadingRiderHistory ? null : loadRiderHistory,
      icon: const Icon(Icons.history),
      label: Text(loadingRiderHistory ? 'ইতিহাস লোড হচ্ছে...' : 'আমার Ride History'),
    ),
    ...riderHistory.take(10).map((ride) => Card(child: ListTile(
      title: Text('${ride['pickup_address']} → ${ride['destination_address']}', maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text('Status: ${ride['ride_status']} · ৳${ride['final_fare'] ?? ride['estimated_fare'] ?? '—'}'),
      trailing: IconButton(icon: const Icon(Icons.edit_location_alt), tooltip: 'এই Ride পরিচালনা করুন',
        onPressed: () => rideId.text = ride['ride_id'].toString()),
    ))),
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
    const Text('নোট: Rider Online থাকলে Background GPS ও কাছাকাছি Ride matching চালু থাকবে। কমিশন সাপ্তাহিকভাবে জমা দিন।'),
  ]);
}

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});
  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  dynamic summary;
  List<dynamic> adminRiders = [], adminUsers = [], pendingVehicles = [], remittances = [], sosAlerts = [], pendingPayments = [], adminSupportTickets = [];
  final adminSearch = TextEditingController();
  final commissionPercentController = TextEditingController(text: '10');
  final notificationTitleController = TextEditingController();
  final notificationMessageController = TextEditingController();
  final notificationUserIdController = TextEditingController();
  String userRoleFilter = 'all';
  bool managementLoading = false;
  String message = '';
  bool loading = false;
  final Map<String, Map<String, TextEditingController>> fareControllers = {
    for (final type in ['bike', 'car'])
      type: {
        'base': TextEditingController(),
        'perKm': TextEditingController(),
        'perMinute': TextEditingController(),
        'minimum': TextEditingController(),
      },
  };

  @override
  void initState() {
    super.initState();
    loadFares();
    loadManagement();
  }

  @override
  void dispose() {
    adminSearch.dispose();
    commissionPercentController.dispose();
    notificationTitleController.dispose();
    notificationMessageController.dispose();
    notificationUserIdController.dispose();
    for (final group in fareControllers.values) {
      for (final controller in group.values) { controller.dispose(); }
    }
    super.dispose();
  }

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


  Future<void> loadManagement() async {
    setState(() { managementLoading = true; });
    try {
      final results = await Future.wait([
        RideApi.adminRiders(),
        RideApi.adminPendingVehicles(),
        RideApi.adminRemittances(),
        RideApi.adminSosAlerts(),
        RideApi.adminUsers(role: userRoleFilter == 'all' ? null : userRoleFilter,
          search: adminSearch.text.trim().isEmpty ? null : adminSearch.text.trim()),
        RideApi.adminPendingPayments(),
        Supabase.instance.client.rpc('rbd_admin_support_list_v1'),
      ]);
      if (!mounted) return;
      setState(() {
        adminRiders = results[0]; pendingVehicles = results[1];
        remittances = results[2]; sosAlerts = results[3]; adminUsers = results[4];
        pendingPayments = results[5]; adminSupportTickets = results[6];
      });
    } catch (e) {
      if (mounted) setState(() => message = 'Admin Management লোড হয়নি: ' + e.toString());
    } finally { if (mounted) setState(() => managementLoading = false); }
  }

  Future<void> replySupportTicket(Map ticket) async {
    final controller = TextEditingController();
    final ticketId = ticket['ticket_id']?.toString();
    if (ticketId == null) return;
    final reply = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Support Reply'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 4,
          maxLength: 1000,
          decoration: const InputDecoration(labelText: 'উত্তর লিখুন', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('পাঠান')),
        ],
      ),
    );
    controller.dispose();
    if (reply == null || reply.isEmpty) return;
    setState(() => loading = true);
    try {
      await Supabase.instance.client.rpc('rbd_admin_reply_support_v1', params: {
        'p_ticket_id': ticketId,
        'p_reply': reply,
        'p_status': 'resolved',
      });
      await loadManagement();
      if (mounted) setState(() => message = 'Support উত্তর পাঠানো হয়েছে।');
    } catch (e) {
      if (mounted) setState(() => message = 'Support উত্তর পাঠানো যায়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> reviewVehicle(String id, String decision) async {
    setState(() { loading = true; });
    try {
      await RideApi.adminReviewVehicle(id, decision);
      await loadManagement();
      if (mounted) setState(() => message = 'Vehicle ' + decision + ' হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = e.toString()); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> reviewRemittance(String id, String decision) async {
    setState(() { loading = true; });
    try {
      await RideApi.adminReviewRemittance(id, decision);
      await loadManagement();
      if (mounted) setState(() => message = 'Commission ' + decision + ' হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = e.toString()); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> verifyCustomerPayment(String id, String decision) async {
    setState(() { loading = true; });
    try {
      await RideApi.adminVerifyPayment(id, decision);
      await loadManagement();
      if (mounted) setState(() => message = 'Customer cash payment ' + decision + ' হিসেবে সংরক্ষণ হয়েছে।');
    } catch (e) {
      if (mounted) setState(() => message = 'Payment update হয়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> saveCommissionPercent() async {
    final percent = double.tryParse(commissionPercentController.text.trim());
    if (percent == null || percent < 0 || percent > 100) {
      setState(() => message = 'কমিশন ০ থেকে ১০০-এর মধ্যে দিন।');
      return;
    }
    setState(() { loading = true; });
    try {
      await RideApi.adminSetCommission(percent);
      if (mounted) setState(() => message = 'Admin Commission ' + percent.toString() + '% সংরক্ষণ হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = 'Commission update হয়নি: $e'); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> updateSos(String id, String status) async {
    setState(() { loading = true; });
    try {
      await RideApi.adminUpdateSos(id, status);
      await loadManagement();
      if (mounted) setState(() => message = 'SOS status আপডেট হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = 'SOS update হয়নি: $e'); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> broadcastNotification() async {
    setState(() { loading = true; });
    try {
      final count = await RideApi.adminBroadcastNotification(
        notificationTitleController.text.trim(), notificationMessageController.text.trim());
      if (mounted) setState(() => message = '$count জন User-কে notification পাঠানো হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = 'Notification পাঠানো যায়নি: $e'); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> sendUserNotification() async {
    setState(() { loading = true; });
    try {
      final id = await RideApi.adminSendNotification(
        notificationUserIdController.text.trim(),
        notificationTitleController.text.trim(),
        notificationMessageController.text.trim());
      if (mounted) setState(() => message = 'Notification পাঠানো হয়েছে: $id');
    } catch (e) { if (mounted) setState(() => message = 'Notification পাঠানো যায়নি: $e'); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> loadFares() async {
    setState(() { loading = true; message = ''; });
    try {
      final rows = await RideApi.adminFares();
      if (!mounted) return;
      for (final row in rows) {
        final fields = fareControllers[row['vehicle_type'] as String];
        if (fields == null) continue;
        fields['base']!.text = row['base_fare'].toString();
        fields['perKm']!.text = row['per_km'].toString();
        fields['perMinute']!.text = row['per_minute'].toString();
        fields['minimum']!.text = row['minimum_fare'].toString();
      }
    } catch (e) {
      if (mounted) setState(() => message = 'ভাড়ার সেটিং লোড হয়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> saveFare(String type) async {
    setState(() { loading = true; message = ''; });
    try {
      final fields = fareControllers[type]!;
      double read(String key) {
        final value = double.tryParse(fields[key]!.text.trim());
        if (value == null || value < 0) throw FormatException('সঠিক অঙ্ক লিখুন');
        return value;
      }
      await RideApi.updateFare(
        vehicleType: type,
        baseFare: read('base'),
        perKm: read('perKm'),
        perMinute: read('perMinute'),
        minimumFare: read('minimum'),
      );
      await loadFares();
      if (mounted) setState(() => message = '${type.toUpperCase()} ভাড়া সংরক্ষণ হয়েছে।');
    } catch (e) {
      if (mounted) setState(() => message = 'ভাড়া সংরক্ষণ হয়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget fareEditor(String type, String title) {
    final fields = fareControllers[type]!;
    Widget field(String key, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: fields[key],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    );
    return Card(child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        field('base', 'বেস ভাড়া (৳)'),
        field('perKm', 'প্রতি কিলোমিটার (৳)'),
        field('perMinute', 'প্রতি মিনিট (৳)'),
        field('minimum', 'সর্বনিম্ন ভাড়া (৳)'),
        FilledButton(onPressed: loading ? null : () => saveFare(type), child: Text('$title ভাড়া সংরক্ষণ')),
      ]),
    ));
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Text('Admin Dashboard', style: Theme.of(context).textTheme.headlineSmall),
    const Text('শুধু Admin role অনুমোদিত হলে backend এই তথ্য দেবে।'),
    const SizedBox(height: 12),
    FilledButton(onPressed: loading ? null : load, child: Text(loading ? 'লোড হচ্ছে...' : 'Dashboard Summary')),
    if (summary != null) SelectableText(summary.toString()),
    const SizedBox(height: 16),
    Text('ভাড়া নিয়ন্ত্রণ', style: Theme.of(context).textTheme.titleLarge),
    const Text('এই পরিবর্তন Customer App-এর পরবর্তী বুকিংয়ে কার্যকর হবে।'),
    fareEditor('bike', 'Bike'),
    fareEditor('car', 'Car'),
    OutlinedButton(onPressed: loading ? null : loadFares, child: const Text('বর্তমান ভাড়া আবার লোড করুন')),
    if (message.isNotEmpty) SelectableText(message),

    const Divider(height: 32),
    Row(children: [
      Expanded(child: Text('Rider ও Vehicle Approval', style: Theme.of(context).textTheme.titleLarge)),
      IconButton(onPressed: managementLoading ? null : loadManagement, icon: const Icon(Icons.refresh)),
    ]),
    if (managementLoading) const LinearProgressIndicator(),
    Text('Rider তালিকা: ' + adminRiders.length.toString() + ' জন'),
    ...adminRiders.map((r) => Card(child: ListTile(
      leading: Icon(Icons.circle, color: r['is_online'] == true ? Colors.green : Colors.grey, size: 13),
      title: Text(r['full_name']?.toString() ?? 'নাম নেই'),
      subtitle: Text((r['phone'] ?? 'ফোন নেই').toString() + ' · ' + (r['is_online'] == true ? 'Online' : 'Offline')),
    ))),
    Text('Pending Vehicle: ' + pendingVehicles.length.toString(), style: Theme.of(context).textTheme.titleMedium),
    ...pendingVehicles.map((v) => Card(child: ListTile(
      title: Text('${v['vehicle_type']} · ${v['brand'] ?? ''} ${v['model'] ?? ''}'),
      subtitle: Text('${v['rider_name'] ?? 'Rider'} · ${v['phone'] ?? ''}\nরেজিস্ট্রেশন: ${v['registration_number'] ?? '—'}'),
      isThreeLine: true,
      trailing: Wrap(children: [
        IconButton(onPressed: loading ? null : () => reviewVehicle(v['vehicle_id'].toString(), 'approved'), icon: const Icon(Icons.check_circle, color: Colors.green)),
        IconButton(onPressed: loading ? null : () => reviewVehicle(v['vehicle_id'].toString(), 'rejected'), icon: const Icon(Icons.cancel, color: Colors.red)),
      ]),
    ))),
    const Divider(height: 32),
    Row(children: [
      Expanded(child: Text('Customer Support Requests', style: Theme.of(context).textTheme.titleLarge)),
      IconButton(onPressed: managementLoading ? null : loadManagement, icon: const Icon(Icons.refresh)),
    ]),
    Text('মোট Support Request: ${adminSupportTickets.length}'),
    ...adminSupportTickets.map((ticket) => Card(child: ListTile(
      leading: const Icon(Icons.support_agent),
      title: Text('${ticket['subject'] ?? 'Support'}'),
      subtitle: Text('${ticket['user_name'] ?? 'User'} · ${ticket['phone'] ?? ''}\n${ticket['message'] ?? ''}\nStatus: ${ticket['ticket_status'] ?? ''}${ticket['admin_reply'] == null ? '' : '\\nReply: ${ticket['admin_reply']}'}'),
      isThreeLine: true,
      trailing: IconButton(
        tooltip: 'Reply',
        onPressed: loading ? null : () => replySupportTicket(Map<String, dynamic>.from(ticket as Map)),
        icon: const Icon(Icons.reply),
      ),
    ))),
    const Divider(height: 32),
    Text('Commission Remittance Review', style: Theme.of(context).textTheme.titleLarge),
    ...remittances.map((m) => Card(child: ListTile(
      title: Text('${m['rider_name'] ?? 'Rider'} · ৳${m['amount']}'),
      subtitle: Text('${m['payment_method']} · ${m['payment_status']}\nRef: ${m['transaction_reference'] ?? '—'}'),
      isThreeLine: true,
      trailing: m['payment_status'] == 'pending' ? Wrap(children: [
        IconButton(onPressed: loading ? null : () => reviewRemittance(m['remittance_id'].toString(), 'paid'), icon: const Icon(Icons.check, color: Colors.green)),
        IconButton(onPressed: loading ? null : () => reviewRemittance(m['remittance_id'].toString(), 'rejected'), icon: const Icon(Icons.close, color: Colors.red)),
      ]) : Text(m['payment_status'].toString()),
    ))),
    const Divider(height: 32),
    Text('Customer Cash Payment Verification', style: Theme.of(context).textTheme.titleLarge),
    const Text('Rider-এর কাছ থেকে নগদ ভাড়া পাওয়ার বিষয়টি যাচাই করে তারপর Paid করুন।'),
    Text('Pending payment: ${pendingPayments.length}'),
    ...pendingPayments.map((p) => Card(child: ListTile(
      title: Text('${p['customer_name'] ?? 'Customer'} · ৳${p['amount']}'),
      subtitle: Text('Ride: ${p['ride_id']} · ${p['payment_method']} · ${p['payment_status']}'),
      isThreeLine: true,
      trailing: Wrap(children: [
        IconButton(
          tooltip: 'Cash received / Paid',
          onPressed: loading ? null : () => verifyCustomerPayment(p['payment_id'].toString(), 'paid'),
          icon: const Icon(Icons.check_circle, color: Colors.green),
        ),
        IconButton(
          tooltip: 'Payment failed',
          onPressed: loading ? null : () => verifyCustomerPayment(p['payment_id'].toString(), 'failed'),
          icon: const Icon(Icons.cancel, color: Colors.red),
        ),
      ]),
    ))),
    const Divider(height: 32),
    Text('Customer / User Management', style: Theme.of(context).textTheme.titleLarge),
    TextField(controller: adminSearch, decoration: const InputDecoration(labelText: 'নাম বা ফোন দিয়ে খুঁজুন', border: OutlineInputBorder()), onSubmitted: (_) => loadManagement()),
    const SizedBox(height: 8),
    DropdownButtonFormField<String>(
      value: userRoleFilter,
      decoration: const InputDecoration(labelText: 'Role Filter', border: OutlineInputBorder()),
      items: const [
        DropdownMenuItem(value: 'all', child: Text('সব User')),
        DropdownMenuItem(value: 'customer', child: Text('Customer')),
        DropdownMenuItem(value: 'rider', child: Text('Rider')),
        DropdownMenuItem(value: 'admin', child: Text('Admin')),
      ],
      onChanged: (v) { if (v != null) { userRoleFilter = v; loadManagement(); } },
    ),
    OutlinedButton.icon(onPressed: managementLoading ? null : loadManagement, icon: const Icon(Icons.search), label: const Text('User খুঁজুন')),
    ...adminUsers.map((u) => Card(child: ListTile(
      leading: const Icon(Icons.person_outline),
      title: Text(u['full_name']?.toString() ?? 'নাম নেই'),
      subtitle: Text('${u['phone'] ?? 'ফোন নেই'} · ${u['user_role']}'),
    ))),

    const Divider(height: 32),
    Text('Platform Commission Control', style: Theme.of(context).textTheme.titleLarge),
    const Text('বর্তমান কমিশন ১০%। প্রয়োজন অনুযায়ী পরিবর্তন করুন।'),
    TextField(controller: commissionPercentController, keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: const InputDecoration(labelText: 'Admin Commission (%)', border: OutlineInputBorder())),
    const SizedBox(height: 8),
    FilledButton(onPressed: loading ? null : saveCommissionPercent, child: const Text('Commission সংরক্ষণ')),
    const Divider(height: 32),
    Text('SOS Emergency Alerts', style: Theme.of(context).textTheme.titleLarge),
    Text('মোট SOS: ' + sosAlerts.length.toString()),
    ...sosAlerts.map((a) => Card(child: ListTile(
      leading: const Icon(Icons.sos, color: Colors.red),
      title: Text('${a['user_name'] ?? 'User'} · ${a['phone'] ?? ''}'),
      subtitle: Text('Status: ${a['sos_status']}\n${a['sos_message'] ?? ''}\nLocation: ${a['latitude'] ?? '—'}, ${a['longitude'] ?? '—'}'),
      isThreeLine: true,
      trailing: PopupMenuButton<String>(
        onSelected: (v) => updateSos(a['alert_id'].toString(), v),
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'acknowledged', child: Text('Acknowledged')),
          PopupMenuItem(value: 'resolved', child: Text('Resolved')),
        ],
      ),
    ))),
    const Divider(height: 32),
    Text('Notification Center', style: Theme.of(context).textTheme.titleLarge),
    TextField(controller: notificationTitleController, decoration: const InputDecoration(labelText: 'Notification Title', border: OutlineInputBorder())),
    const SizedBox(height: 8),
    TextField(controller: notificationMessageController, maxLines: 3, decoration: const InputDecoration(labelText: 'Message', border: OutlineInputBorder())),
    const SizedBox(height: 8),
    FilledButton.icon(onPressed: loading ? null : broadcastNotification, icon: const Icon(Icons.campaign), label: const Text('সব User-কে পাঠান')),
    const SizedBox(height: 8),
    TextField(controller: notificationUserIdController, decoration: const InputDecoration(labelText: 'নির্দিষ্ট User ID (ঐচ্ছিক)', border: OutlineInputBorder())),
    OutlinedButton(onPressed: loading ? null : sendUserNotification, child: const Text('নির্দিষ্ট User-কে পাঠান')),
    const Text('নোট: Admin actions backend-এর admin-only RPC দিয়ে যাচাই হয়; user list view-only।'),
  ]);
}
).hasMatch(phone)) {
      setState(() => result = 'বাংলাদেশের সঠিক মোবাইল নম্বর লিখুন।');
      return;
    }
    setState(() => savingProfile = true);
    try {
      await Supabase.instance.client.from('rbd_profiles').update({
        'full_name': name,
        'phone': phone,
      }).eq('id', userId);
      if (mounted) setState(() => result = 'আপনার Profile আপডেট হয়েছে।');
    } catch (e) {
      if (mounted) setState(() => result = 'Profile আপডেট হয়নি: $e');
    } finally {
      if (mounted) setState(() => savingProfile = false);
    }
  }

  Future<void> loadSupportTickets() async {
    if (!mounted) return;
    setState(() => loadingSupport = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;
      final rows = await Supabase.instance.client.from('rbd_support_tickets')
          .select('id, subject, message, status, admin_reply, created_at')
          .eq('user_id', userId).order('created_at', ascending: false).limit(10);
      if (mounted) setState(() => supportTickets = rows);
    } catch (e) {
      if (mounted) setState(() => result = 'Support টিকিট লোড হয়নি: $e');
    } finally {
      if (mounted) setState(() => loadingSupport = false);
    }
  }

  Future<void> submitSupportTicket() async {
    final subject = supportSubject.text.trim();
    final message = supportMessage.text.trim();
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null || subject.isEmpty || message.isEmpty) {
      setState(() => result = 'Support-এর বিষয় ও বিস্তারিত লিখুন।');
      return;
    }
    setState(() => sendingSupport = true);
    try {
      await Supabase.instance.client.from('rbd_support_tickets').insert({
        'user_id': userId,
        'subject': subject,
        'message': message,
      });
      supportSubject.clear();
      supportMessage.clear();
      await loadSupportTickets();
      if (mounted) setState(() => result = 'আপনার Support টিকিট জমা হয়েছে।');
    } catch (e) {
      if (mounted) setState(() => result = 'Support টিকিট জমা হয়নি: $e');
    } finally {
      if (mounted) setState(() => sendingSupport = false);
    }
  }

  Future<void> loadCustomerNotifications() async {
    setState(() => loadingNotifications = true);
    try {
      final rows = await RideApi.myNotifications();
      if (mounted) setState(() => customerNotifications = rows);
    } catch (e) {
      if (mounted) setState(() => result = 'Notification পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => loadingNotifications = false);
    }
  }

  Future<void> readCustomerNotification(String id) async {
    try {
      await RideApi.markNotificationRead(id);
      await loadCustomerNotifications();
    } catch (e) {
      if (mounted) setState(() => result = 'Notification update হয়নি: $e');
    }
  }

  Future<void> cancelCurrentRide() async {
    final id = trackingRideId.text.trim();
    if (id.isEmpty) {
      setState(() => result = 'প্রথমে Ride ID দিন বা বুকিং করুন।');
      return;
    }
    setState(() => loading = true);
    try {
      await RideApi.cancelRide(id);
      trackingTimer?.cancel();
      await refreshTrackedRide();
      if (mounted) setState(() => result = 'আপনার Ride বাতিল করা হয়েছে।');
    } catch (e) {
      if (mounted) setState(() => result = 'Ride বাতিল করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> sendEmergencySos() async {
    setState(() => loading = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('SOS পাঠানোর আগে ফোনের GPS চালু করুন।');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('SOS-এর জন্য Location permission প্রয়োজন।');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      final id = trackingRideId.text.trim();
      final alertId = await RideApi.sendSos(
        rideId: id.isEmpty ? null : id,
        latitude: position.latitude,
        longitude: position.longitude,
        message: 'Customer emergency alert from Ride BD',
      );
      if (mounted) setState(() => result = 'SOS Alert Admin-এর কাছে পাঠানো হয়েছে। Alert ID: $alertId');
    } catch (e) {
      if (mounted) setState(() => result = 'SOS পাঠানো যায়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String pointLabel(LatLng? point) => point == null
      ? 'এখনো নির্বাচন করা হয়নি'
      : '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[
      if (riderPoint != null)
        Marker(
          point: riderPoint!,
          width: 58,
          height: 58,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF087F5B), width: 3),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
            ),
            child: Icon(
              trackedRide?['vehicle_type']?.toString() == 'car'
                  ? Icons.directions_car_filled
                  : Icons.two_wheeler,
              color: const Color(0xFF087F5B),
              size: 30,
            ),
          ),
        ),
      if (pickupPoint != null)
        Marker(
          point: pickupPoint!,
          width: 44,
          height: 48,
          child: const Icon(Icons.location_pin, color: Colors.green, size: 42),
        ),
      if (destinationPoint != null)
        Marker(
          point: destinationPoint!,
          width: 44,
          height: 48,
          child: const Icon(Icons.location_pin, color: Colors.red, size: 42),
        ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF075B45), Color(0xFF0A9A70)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [BoxShadow(color: Color(0x22075B45), blurRadius: 16, offset: Offset(0, 7))],
          ),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Ride BD', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, letterSpacing: 1)),
              const SizedBox(height: 7),
              const Text('আপনার যাত্রা\nএখনই শুরু হোক!', style: TextStyle(color: Colors.white, fontSize: 23, height: 1.2, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Text('নিরাপদ, সহজ ও সাশ্রয়ী যাতায়াত', style: TextStyle(color: Colors.white, fontSize: 12)),
            ])),
            const SizedBox(width: 8),
            Container(width: 82, height: 82, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .15), borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.directions_car_filled_rounded, color: Colors.white, size: 48)),
          ]),
        ),
        OutlinedButton.icon(
          onPressed: loadingNotifications ? null : loadCustomerNotifications,
          icon: const Icon(Icons.notifications_active_outlined),
          label: Text(loadingNotifications ? 'Notification লোড হচ্ছে...' : 'আমার Notification'),
        ),
        ...customerNotifications.take(5).map((item) => Card(
          child: ListTile(
            leading: Icon(item['is_read'] == true ? Icons.notifications_none : Icons.notifications_active,
              color: item['is_read'] == true ? Colors.grey : const Color(0xFF087F5B)),
            title: Text(item['title']?.toString() ?? 'Notification'),
            subtitle: Text(item['message']?.toString() ?? ''),
            trailing: item['is_read'] == true ? null : IconButton(
              tooltip: 'পড়া হয়েছে',
              icon: const Icon(Icons.done),
              onPressed: () => readCustomerNotification(item['id'].toString()),
            ),
          ),
        )),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('সাহায্য ও Support', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                const SizedBox(height: 8),
                TextField(
                  controller: supportSubject,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'সমস্যার বিষয়', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: supportMessage,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: const InputDecoration(labelText: 'বিস্তারিত লিখুন', border: OutlineInputBorder()),
                ),
                FilledButton.icon(
                  onPressed: sendingSupport ? null : submitSupportTicket,
                  icon: const Icon(Icons.support_agent),
                  label: Text(sendingSupport ? 'জমা হচ্ছে...' : 'Support Request পাঠান'),
                ),
                TextButton.icon(
                  onPressed: loadingSupport ? null : loadSupportTickets,
                  icon: const Icon(Icons.history),
                  label: Text(loadingSupport ? 'লোড হচ্ছে...' : 'আমার Support Request'),
                ),
                ...supportTickets.map((ticket) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(ticket['subject']?.toString() ?? 'Support'),
                  subtitle: Text('অবস্থা: ${ticket['status']}'
                    '${ticket['admin_reply'] == null ? '' : '\\nAdmin Reply: ${ticket['admin_reply']}'}'),
                  leading: const Icon(Icons.support_agent),
                )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('আপনার যাত্রা কোথায়?', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: const Color(0xFF123B32))),
        const SizedBox(height: 6),
        const Text('Bike বা Car বেছে নিন, তারপর ম্যাপে Pickup ও Destination নির্বাচন করুন।', style: TextStyle(color: Color(0xFF687A74))),
        const SizedBox(height: 14),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'bike', label: Text('Bike'), icon: Icon(Icons.two_wheeler)),
            ButtonSegment(value: 'car', label: Text('Car'), icon: Icon(Icons.directions_car)),
          ],
          selected: {vehicle},
          onSelectionChanged: (v) => setState(() => vehicle = v.first),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: pickup,
          onChanged: (value) => onPlaceQueryChanged(value, true),
          decoration: const InputDecoration(
            labelText: 'Pickup এলাকা/স্থান লিখুন',
            hintText: 'যেমন: মহাখালী, উত্তরা, গুলশান',
            prefixIcon: Icon(Icons.trip_origin),
            border: OutlineInputBorder(),
          ),
        ),
        if (searchingPlaces && activePlaceField == 'pickup') const LinearProgressIndicator(),
        placeSuggestionList(true),
        const SizedBox(height: 10),
        TextField(
          controller: destination,
          onChanged: (value) => onPlaceQueryChanged(value, false),
          decoration: const InputDecoration(
            labelText: 'গন্তব্যের এলাকা/স্থান লিখুন',
            hintText: 'যেমন: মিরপুর, বনানী, মতিঝিল',
            prefixIcon: Icon(Icons.place),
            border: OutlineInputBorder(),
          ),
        ),
        if (searchingPlaces && activePlaceField == 'destination') const LinearProgressIndicator(),
        placeSuggestionList(false),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: locating ? null : useCurrentLocation,
          icon: const Icon(Icons.my_location),
          label: Text(locating ? 'আপনার অবস্থান নেওয়া হচ্ছে...' : 'বর্তমান অবস্থানকে Pickup করুন'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                selected: selectingPickup,
                avatar: const Icon(Icons.trip_origin, color: Colors.green),
                label: const Text('Pickup বাছুন'),
                onSelected: (_) => setState(() => selectingPickup = true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ChoiceChip(
                selected: !selectingPickup,
                avatar: const Icon(Icons.location_on, color: Colors.red),
                label: const Text('Destination বাছুন'),
                onSelected: (_) => setState(() => selectingPickup = false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 330,
            child: FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: _dhaka,
                initialZoom: 12,
                onTap: (tapPosition, point) => choosePoint(point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.ridebd.app',
                ),
                if (routePoints.isNotEmpty) PolylineLayer(polylines: [Polyline(points: routePoints, strokeWidth: 4, color: Colors.blue)]),
                MarkerLayer(markers: markers),
                RichAttributionWidget(
                  attributions: [TextSourceAttribution('© OpenStreetMap contributors')],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text('ম্যাপে ট্যাপ করে জায়গা নির্বাচন করুন। ঠিকানা স্বয়ংক্রিয়ভাবে খোঁজা হবে। সবুজ পিন = Pickup, লাল পিন = Destination, সবুজ গাড়ি/বাইক = আপনার Rider-এর বর্তমান অবস্থান।'),
        if (resolvingAddress) const Padding(padding: EdgeInsets.only(top: 6), child: LinearProgressIndicator()),
        if (loadingRoute) const Padding(padding: EdgeInsets.only(top: 6), child: LinearProgressIndicator()),
        if (routeKm != null && routeMinutes != null)
          Card(child: ListTile(leading: const Icon(Icons.route), title: Text('আনুমানিক রাস্তার দূরত্ব: ${routeKm!.toStringAsFixed(1)} কিমি'), subtitle: Text('আনুমানিক সময়: ${routeMinutes!} মিনিট। ট্রাফিক ও বাস্তব রাস্তার কারণে পরিবর্তিত হতে পারে।'))),
        if (estimatedFare != null)
          Card(child: ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: Text('আনুমানিক ভাড়া: ৳${estimatedFare!.toStringAsFixed(0)}'),
            subtitle: const Text('রাস্তার রুট ও আনুমানিক সময় ধরে প্রাথমিক হিসাব। বুকিংয়ের সময় সার্ভার রুট-দূরত্ব দিয়ে ভাড়া নিশ্চিত করবে।'),
          )),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pickup: ${pointLabel(pickupPoint)}'),
                const SizedBox(height: 6),
                Text('Destination: ${pointLabel(destinationPoint)}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text('আপনার বুকিং ট্র্যাক করুন', style: TextStyle(fontWeight: FontWeight.bold)),
        TextField(controller: trackingRideId, decoration: const InputDecoration(labelText: 'Ride ID', border: OutlineInputBorder())),
        const SizedBox(height: 6),
        OutlinedButton.icon(onPressed: startRideTracking, icon: const Icon(Icons.gps_fixed), label: const Text('রাইডের অবস্থা দেখুন')),
        if (trackedRide != null)
          Card(child: ListTile(
            leading: Icon(
              trackedRide!['vehicle_type']?.toString() == 'car'
                  ? Icons.directions_car_filled
                  : Icons.two_wheeler,
              color: const Color(0xFF087F5B),
            ),
            title: Text('রাইডের অবস্থা: ${trackedRide!['status']}'),
            subtitle: Text(
              'ভাড়া: ৳${trackedRide!['estimated_fare'] ?? '—'}\\n'
              '${riderPoint == null ? 'Rider এখনো GPS পাঠাননি।' : 'Rider-এর অবস্থান ম্যাপে দেখানো হচ্ছে।'}',
            ),
            trailing: IconButton(
              tooltip: 'অবস্থান আপডেট',
              onPressed: refreshTrackedRide,
              icon: const Icon(Icons.refresh),
            ),
          )),
        if (trackedRide != null && trackedRide!['status'] == 'requested')
          OutlinedButton.icon(
            onPressed: loading ? null : cancelCurrentRide,
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('বুকিং বাতিল করুন'),
          ),
        if (trackedRide != null && ['accepted', 'driver_arriving', 'in_progress'].contains(trackedRide!['status']))
          FilledButton.tonalIcon(
            onPressed: loading ? null : sendEmergencySos,
            icon: const Icon(Icons.sos),
            label: const Text('জরুরি SOS পাঠান'),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: loadingHistory ? null : loadCustomerHistory,
          icon: const Icon(Icons.history),
          label: Text(loadingHistory ? 'ইতিহাস লোড হচ্ছে...' : 'আমার যাত্রার ইতিহাস'),
        ),
        ...customerHistory.take(10).map((ride) => Card(
          child: ListTile(
            leading: Icon(ride['vehicle_type'] == 'car' ? Icons.directions_car : Icons.two_wheeler),
            title: Text('${ride['pickup_address']} → ${ride['destination_address']}', maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text('Status: ${ride['ride_status']} · ৳${ride['final_fare'] ?? ride['estimated_fare'] ?? '—'}'),
            trailing: Wrap(
              spacing: 0,
              children: [
                IconButton(
                  tooltip: 'এই Ride ট্র্যাক করুন',
                  icon: const Icon(Icons.gps_fixed),
                  onPressed: () {
                    trackingRideId.text = ride['ride_id'].toString();
                    startRideTracking();
                  },
                ),
                if (ride['ride_status'] == 'completed' && ride['rider_user_id'] != null)
                  IconButton(
                    tooltip: 'ড্রাইভারকে রেটিং দিন',
                    icon: const Icon(Icons.star_rate_rounded, color: Colors.amber),
                    onPressed: () => rateCompletedRide(Map<String, dynamic>.from(ride as Map)),
                  ),
              ],
            ),
          ),
        )),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.payments_outlined),
          title: Text('পেমেন্ট: Cash'),
          subtitle: Text('ভাড়া সার্ভারের হিসাব অনুযায়ী নিশ্চিত হবে।'),
        ),
        FilledButton.icon(
          onPressed: loading ? null : book,
          icon: const Icon(Icons.local_taxi),
          label: Text(loading ? 'বুকিং পাঠানো হচ্ছে...' : 'রাইড বুক করুন'),
        ),
        if (result.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(result),
          ),
        ],
      ],
    );
  }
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
  List<dynamic> availableRides = [];
  bool loadingAvailableRides = false;
  List<dynamic> riderHistory = [];
  bool loadingRiderHistory = false;
  List<dynamic> riderNotifications = [];
  bool loadingNotifications = false;
  StreamSubscription<Position>? locationSubscription;
  Timer? rideRefreshTimer;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    locationSubscription?.cancel();
    rideRefreshTimer?.cancel();
    rideId.dispose();
    commissionAmount.dispose();
    commissionReference.dispose();
    super.dispose();
  }

  Future<void> startGpsAndMatching() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('Rider GPS permission প্রয়োজন');
      }
      if (permission != LocationPermission.always) {
        await Geolocator.openAppSettings();
        throw Exception('Background GPS চালাতে App Settings > Location থেকে “Allow all the time” দিন, তারপর আবার Online করুন।');
      }
      if (!await Geolocator.isLocationServiceEnabled()) throw Exception('ফোনের GPS চালু করুন');
      final gpsSettings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 30,
        intervalDuration: Duration(seconds: 10),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: 'Ride BD Rider GPS',
          notificationText: 'আপনি Online আছেন — Rider অবস্থান আপডেট হচ্ছে',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
      final first = await Geolocator.getCurrentPosition(locationSettings: gpsSettings);
      await RideApi.updateRiderLocation(first.latitude, first.longitude);
      await locationSubscription?.cancel();
      locationSubscription = Geolocator.getPositionStream(locationSettings: gpsSettings).listen((position) {
        RideApi.updateRiderLocation(position.latitude, position.longitude).catchError((_) {});
      });
      rideRefreshTimer?.cancel();
      await loadAvailableRides();
      rideRefreshTimer = Timer.periodic(const Duration(seconds: 10), (_) => loadAvailableRides());
    } catch (e) {
      try { await RideApi.setRiderOnline(false); } catch (_) {}
      if (mounted) setState(() {
        online = false;
        message = 'GPS/Matching চালু হয়নি, তাই আপনাকে Offline করা হয়েছে: $e';
      });
    }
  }

  Future<void> stopGpsAndMatching() async {
    await locationSubscription?.cancel();
    locationSubscription = null;
    rideRefreshTimer?.cancel();
    rideRefreshTimer = null;
  }

  Future<void> loadAvailableRides() async {
    if (loadingAvailableRides || !online) return;
    loadingAvailableRides = true;
    try {
      final rows = await RideApi.availableRides();
      if (mounted) {
        setState(() {
          availableRides = rows;
          message = rows.isEmpty ? '১৫ কিমির মধ্যে এখন কোনো নতুন রাইড নেই।' : 'কাছের ' + rows.length.toString() + 'টি রাইড পাওয়া গেছে।';
        });
      }
    } catch (e) {
      if (mounted && online) setState(() => message = 'রাইড খুঁজতে সমস্যা হয়েছে: ' + e.toString());
    } finally {
      loadingAvailableRides = false;
    }
  }

  Future<void> acceptAvailableRide(String id) async {
    await runAction(() async {
      await RideApi.acceptRide(id);
      if (mounted) setState(() => availableRides.removeWhere((r) => r['ride_id'].toString() == id));
      rideId.text = id;
      await loadAvailableRides();
    }, 'Ride গ্রহণ করা হয়েছে');
  }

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
  
  Future<void> loadRiderHistory() async {
    setState(() => loadingRiderHistory = true);
    try {
      final rows = await RideApi.riderRideHistory();
      if (mounted) setState(() => riderHistory = rows);
    } catch (e) {
      if (mounted) setState(() => message = 'Rider history পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => loadingRiderHistory = false);
    }
  }

  Future<void> loadRiderNotifications() async {
    setState(() => loadingNotifications = true);
    try {
      final rows = await RideApi.myNotifications();
      if (mounted) setState(() => riderNotifications = rows);
    } catch (e) {
      if (mounted) setState(() => message = 'Notification পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => loadingNotifications = false);
    }
  }

  Future<void> readRiderNotification(String id) async {
    try {
      await RideApi.markNotificationRead(id);
      await loadRiderNotifications();
    } catch (e) {
      if (mounted) setState(() => message = 'Notification update হয়নি: $e');
    }
  }

  Future<void> cancelAssignedRide() async {
    final id = rideId.text.trim();
    if (id.isEmpty) {
      setState(() => message = 'প্রথমে Ride ID দিন।');
      return;
    }
    await runAction(() => RideApi.cancelRide(id), 'Ride বাতিল করা হয়েছে।');
  }

  Future<void> sendRiderSos() async {
    final id = rideId.text.trim();
    setState(() => loading = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('SOS পাঠানোর আগে GPS চালু করুন।');
      }
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('SOS-এর জন্য Location permission প্রয়োজন।');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      final alertId = await RideApi.sendSos(
        rideId: id.isEmpty ? null : id,
        latitude: position.latitude,
        longitude: position.longitude,
        message: 'Rider emergency alert from Ride BD',
      );
      if (mounted) setState(() => message = 'SOS Admin-এর কাছে পাঠানো হয়েছে: $alertId');
    } catch (e) {
      if (mounted) setState(() => message = 'SOS পাঠানো যায়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF123B32), Color(0xFF087F5B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(children: [
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('RIDE BD PARTNER', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text('Rider Dashboard', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
          SizedBox(height: 4),
          Text('আপনার আয়, আপনার যাত্রা', style: TextStyle(color: Colors.white70, fontSize: 12)),
        ])),
        const Icon(Icons.two_wheeler_rounded, color: Colors.white, size: 48),
      ]),
    ),
    OutlinedButton.icon(
      onPressed: loadingNotifications ? null : loadRiderNotifications,
      icon: const Icon(Icons.notifications_active_outlined),
      label: Text(loadingNotifications ? 'Notification লোড হচ্ছে...' : 'আমার Notification'),
    ),
    ...riderNotifications.take(5).map((item) => Card(
      child: ListTile(
        leading: Icon(item['is_read'] == true ? Icons.notifications_none : Icons.notifications_active,
          color: item['is_read'] == true ? Colors.grey : const Color(0xFF087F5B)),
        title: Text(item['title']?.toString() ?? 'Notification'),
        subtitle: Text(item['message']?.toString() ?? ''),
        trailing: item['is_read'] == true ? null : IconButton(
          tooltip: 'পড়া হয়েছে',
          icon: const Icon(Icons.done),
          onPressed: () => readRiderNotification(item['id'].toString()),
        ),
      ),
    )),
    SwitchListTile(
      title: Text(online ? 'Online' : 'Offline'),
      subtitle: const Text('Approved rider account ও approved vehicle প্রয়োজন'),
      value: online,
      onChanged: loading ? null : (v) => runAction(() async {
        await RideApi.setRiderOnline(v);
        if (mounted) setState(() => online = v);
        if (v) { await startGpsAndMatching(); } else { await stopGpsAndMatching(); }
      }, v ? 'আপনি Online হয়েছেন' : 'আপনি Offline হয়েছেন'),
    ),
    const Divider(),
    Row(children: [Expanded(child: Text('কাছাকাছি রাইড (১৫ কিমির মধ্যে)', style: Theme.of(context).textTheme.titleMedium)), IconButton(onPressed: loadAvailableRides, icon: const Icon(Icons.refresh))]),
    if (availableRides.isEmpty) const Text('এখনো কোনো কাছাকাছি বুকিং নেই। Online ও GPS চালু রাখুন।'),
    ...availableRides.map((ride) => Card(child: ListTile(
      title: Text('${ride['vehicle_type']} · ৳${ride['estimated_fare']}'),
      subtitle: Text('${ride['pickup_address']} → ${ride['destination_address']}\\nPickup থেকে ${(ride['distance_km'] as num).toStringAsFixed(1)} কিমি দূরে'),
      isThreeLine: true,
      trailing: FilledButton(onPressed: loading ? null : () => acceptAvailableRide(ride['ride_id'].toString()), child: const Text('Accept')),
    ))),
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
    const SizedBox(height: 8),
    Wrap(spacing: 8, runSpacing: 8, children: [
      OutlinedButton.icon(onPressed: loading ? null : cancelAssignedRide, icon: const Icon(Icons.cancel_outlined), label: const Text('Ride বাতিল')),
      FilledButton.tonalIcon(onPressed: loading ? null : sendRiderSos, icon: const Icon(Icons.sos), label: const Text('জরুরি SOS')),
    ]),
    OutlinedButton.icon(
      onPressed: loadingRiderHistory ? null : loadRiderHistory,
      icon: const Icon(Icons.history),
      label: Text(loadingRiderHistory ? 'ইতিহাস লোড হচ্ছে...' : 'আমার Ride History'),
    ),
    ...riderHistory.take(10).map((ride) => Card(child: ListTile(
      title: Text('${ride['pickup_address']} → ${ride['destination_address']}', maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text('Status: ${ride['ride_status']} · ৳${ride['final_fare'] ?? ride['estimated_fare'] ?? '—'}'),
      trailing: IconButton(icon: const Icon(Icons.edit_location_alt), tooltip: 'এই Ride পরিচালনা করুন',
        onPressed: () => rideId.text = ride['ride_id'].toString()),
    ))),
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
    const Text('নোট: Rider Online থাকলে Background GPS ও কাছাকাছি Ride matching চালু থাকবে। কমিশন সাপ্তাহিকভাবে জমা দিন।'),
  ]);
}

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});
  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  dynamic summary;
  List<dynamic> adminRiders = [], adminUsers = [], pendingVehicles = [], remittances = [], sosAlerts = [], pendingPayments = [];
  final adminSearch = TextEditingController();
  final commissionPercentController = TextEditingController(text: '10');
  final notificationTitleController = TextEditingController();
  final notificationMessageController = TextEditingController();
  final notificationUserIdController = TextEditingController();
  String userRoleFilter = 'all';
  bool managementLoading = false;
  String message = '';
  bool loading = false;
  final Map<String, Map<String, TextEditingController>> fareControllers = {
    for (final type in ['bike', 'car'])
      type: {
        'base': TextEditingController(),
        'perKm': TextEditingController(),
        'perMinute': TextEditingController(),
        'minimum': TextEditingController(),
      },
  };

  @override
  void initState() {
    super.initState();
    loadFares();
    loadManagement();
  }

  @override
  void dispose() {
    adminSearch.dispose();
    commissionPercentController.dispose();
    notificationTitleController.dispose();
    notificationMessageController.dispose();
    notificationUserIdController.dispose();
    for (final group in fareControllers.values) {
      for (final controller in group.values) { controller.dispose(); }
    }
    super.dispose();
  }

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


  Future<void> loadManagement() async {
    setState(() { managementLoading = true; });
    try {
      final results = await Future.wait([
        RideApi.adminRiders(),
        RideApi.adminPendingVehicles(),
        RideApi.adminRemittances(),
        RideApi.adminSosAlerts(),
        RideApi.adminUsers(role: userRoleFilter == 'all' ? null : userRoleFilter,
          search: adminSearch.text.trim().isEmpty ? null : adminSearch.text.trim()),
        RideApi.adminPendingPayments(),
      ]);
      if (!mounted) return;
      setState(() {
        adminRiders = results[0]; pendingVehicles = results[1];
        remittances = results[2]; sosAlerts = results[3]; adminUsers = results[4];
        pendingPayments = results[5];
      });
    } catch (e) {
      if (mounted) setState(() => message = 'Admin Management লোড হয়নি: ' + e.toString());
    } finally { if (mounted) setState(() => managementLoading = false); }
  }

  Future<void> reviewVehicle(String id, String decision) async {
    setState(() { loading = true; });
    try {
      await RideApi.adminReviewVehicle(id, decision);
      await loadManagement();
      if (mounted) setState(() => message = 'Vehicle ' + decision + ' হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = e.toString()); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> reviewRemittance(String id, String decision) async {
    setState(() { loading = true; });
    try {
      await RideApi.adminReviewRemittance(id, decision);
      await loadManagement();
      if (mounted) setState(() => message = 'Commission ' + decision + ' হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = e.toString()); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> verifyCustomerPayment(String id, String decision) async {
    setState(() { loading = true; });
    try {
      await RideApi.adminVerifyPayment(id, decision);
      await loadManagement();
      if (mounted) setState(() => message = 'Customer cash payment ' + decision + ' হিসেবে সংরক্ষণ হয়েছে।');
    } catch (e) {
      if (mounted) setState(() => message = 'Payment update হয়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> saveCommissionPercent() async {
    final percent = double.tryParse(commissionPercentController.text.trim());
    if (percent == null || percent < 0 || percent > 100) {
      setState(() => message = 'কমিশন ০ থেকে ১০০-এর মধ্যে দিন।');
      return;
    }
    setState(() { loading = true; });
    try {
      await RideApi.adminSetCommission(percent);
      if (mounted) setState(() => message = 'Admin Commission ' + percent.toString() + '% সংরক্ষণ হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = 'Commission update হয়নি: $e'); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> updateSos(String id, String status) async {
    setState(() { loading = true; });
    try {
      await RideApi.adminUpdateSos(id, status);
      await loadManagement();
      if (mounted) setState(() => message = 'SOS status আপডেট হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = 'SOS update হয়নি: $e'); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> broadcastNotification() async {
    setState(() { loading = true; });
    try {
      final count = await RideApi.adminBroadcastNotification(
        notificationTitleController.text.trim(), notificationMessageController.text.trim());
      if (mounted) setState(() => message = '$count জন User-কে notification পাঠানো হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = 'Notification পাঠানো যায়নি: $e'); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> sendUserNotification() async {
    setState(() { loading = true; });
    try {
      final id = await RideApi.adminSendNotification(
        notificationUserIdController.text.trim(),
        notificationTitleController.text.trim(),
        notificationMessageController.text.trim());
      if (mounted) setState(() => message = 'Notification পাঠানো হয়েছে: $id');
    } catch (e) { if (mounted) setState(() => message = 'Notification পাঠানো যায়নি: $e'); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> loadFares() async {
    setState(() { loading = true; message = ''; });
    try {
      final rows = await RideApi.adminFares();
      if (!mounted) return;
      for (final row in rows) {
        final fields = fareControllers[row['vehicle_type'] as String];
        if (fields == null) continue;
        fields['base']!.text = row['base_fare'].toString();
        fields['perKm']!.text = row['per_km'].toString();
        fields['perMinute']!.text = row['per_minute'].toString();
        fields['minimum']!.text = row['minimum_fare'].toString();
      }
    } catch (e) {
      if (mounted) setState(() => message = 'ভাড়ার সেটিং লোড হয়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> saveFare(String type) async {
    setState(() { loading = true; message = ''; });
    try {
      final fields = fareControllers[type]!;
      double read(String key) {
        final value = double.tryParse(fields[key]!.text.trim());
        if (value == null || value < 0) throw FormatException('সঠিক অঙ্ক লিখুন');
        return value;
      }
      await RideApi.updateFare(
        vehicleType: type,
        baseFare: read('base'),
        perKm: read('perKm'),
        perMinute: read('perMinute'),
        minimumFare: read('minimum'),
      );
      await loadFares();
      if (mounted) setState(() => message = '${type.toUpperCase()} ভাড়া সংরক্ষণ হয়েছে।');
    } catch (e) {
      if (mounted) setState(() => message = 'ভাড়া সংরক্ষণ হয়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget fareEditor(String type, String title) {
    final fields = fareControllers[type]!;
    Widget field(String key, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: fields[key],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    );
    return Card(child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        field('base', 'বেস ভাড়া (৳)'),
        field('perKm', 'প্রতি কিলোমিটার (৳)'),
        field('perMinute', 'প্রতি মিনিট (৳)'),
        field('minimum', 'সর্বনিম্ন ভাড়া (৳)'),
        FilledButton(onPressed: loading ? null : () => saveFare(type), child: Text('$title ভাড়া সংরক্ষণ')),
      ]),
    ));
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Text('Admin Dashboard', style: Theme.of(context).textTheme.headlineSmall),
    const Text('শুধু Admin role অনুমোদিত হলে backend এই তথ্য দেবে।'),
    const SizedBox(height: 12),
    FilledButton(onPressed: loading ? null : load, child: Text(loading ? 'লোড হচ্ছে...' : 'Dashboard Summary')),
    if (summary != null) SelectableText(summary.toString()),
    const SizedBox(height: 16),
    Text('ভাড়া নিয়ন্ত্রণ', style: Theme.of(context).textTheme.titleLarge),
    const Text('এই পরিবর্তন Customer App-এর পরবর্তী বুকিংয়ে কার্যকর হবে।'),
    fareEditor('bike', 'Bike'),
    fareEditor('car', 'Car'),
    OutlinedButton(onPressed: loading ? null : loadFares, child: const Text('বর্তমান ভাড়া আবার লোড করুন')),
    if (message.isNotEmpty) SelectableText(message),

    const Divider(height: 32),
    Row(children: [
      Expanded(child: Text('Rider ও Vehicle Approval', style: Theme.of(context).textTheme.titleLarge)),
      IconButton(onPressed: managementLoading ? null : loadManagement, icon: const Icon(Icons.refresh)),
    ]),
    if (managementLoading) const LinearProgressIndicator(),
    Text('Rider তালিকা: ' + adminRiders.length.toString() + ' জন'),
    ...adminRiders.map((r) => Card(child: ListTile(
      leading: Icon(Icons.circle, color: r['is_online'] == true ? Colors.green : Colors.grey, size: 13),
      title: Text(r['full_name']?.toString() ?? 'নাম নেই'),
      subtitle: Text((r['phone'] ?? 'ফোন নেই').toString() + ' · ' + (r['is_online'] == true ? 'Online' : 'Offline')),
    ))),
    Text('Pending Vehicle: ' + pendingVehicles.length.toString(), style: Theme.of(context).textTheme.titleMedium),
    ...pendingVehicles.map((v) => Card(child: ListTile(
      title: Text('${v['vehicle_type']} · ${v['brand'] ?? ''} ${v['model'] ?? ''}'),
      subtitle: Text('${v['rider_name'] ?? 'Rider'} · ${v['phone'] ?? ''}\nরেজিস্ট্রেশন: ${v['registration_number'] ?? '—'}'),
      isThreeLine: true,
      trailing: Wrap(children: [
        IconButton(onPressed: loading ? null : () => reviewVehicle(v['vehicle_id'].toString(), 'approved'), icon: const Icon(Icons.check_circle, color: Colors.green)),
        IconButton(onPressed: loading ? null : () => reviewVehicle(v['vehicle_id'].toString(), 'rejected'), icon: const Icon(Icons.cancel, color: Colors.red)),
      ]),
    ))),
    const Divider(height: 32),
    Text('Commission Remittance Review', style: Theme.of(context).textTheme.titleLarge),
    ...remittances.map((m) => Card(child: ListTile(
      title: Text('${m['rider_name'] ?? 'Rider'} · ৳${m['amount']}'),
      subtitle: Text('${m['payment_method']} · ${m['payment_status']}\nRef: ${m['transaction_reference'] ?? '—'}'),
      isThreeLine: true,
      trailing: m['payment_status'] == 'pending' ? Wrap(children: [
        IconButton(onPressed: loading ? null : () => reviewRemittance(m['remittance_id'].toString(), 'paid'), icon: const Icon(Icons.check, color: Colors.green)),
        IconButton(onPressed: loading ? null : () => reviewRemittance(m['remittance_id'].toString(), 'rejected'), icon: const Icon(Icons.close, color: Colors.red)),
      ]) : Text(m['payment_status'].toString()),
    ))),
    const Divider(height: 32),
    Text('Customer Cash Payment Verification', style: Theme.of(context).textTheme.titleLarge),
    const Text('Rider-এর কাছ থেকে নগদ ভাড়া পাওয়ার বিষয়টি যাচাই করে তারপর Paid করুন।'),
    Text('Pending payment: ${pendingPayments.length}'),
    ...pendingPayments.map((p) => Card(child: ListTile(
      title: Text('${p['customer_name'] ?? 'Customer'} · ৳${p['amount']}'),
      subtitle: Text('Ride: ${p['ride_id']} · ${p['payment_method']} · ${p['payment_status']}'),
      isThreeLine: true,
      trailing: Wrap(children: [
        IconButton(
          tooltip: 'Cash received / Paid',
          onPressed: loading ? null : () => verifyCustomerPayment(p['payment_id'].toString(), 'paid'),
          icon: const Icon(Icons.check_circle, color: Colors.green),
        ),
        IconButton(
          tooltip: 'Payment failed',
          onPressed: loading ? null : () => verifyCustomerPayment(p['payment_id'].toString(), 'failed'),
          icon: const Icon(Icons.cancel, color: Colors.red),
        ),
      ]),
    ))),
    const Divider(height: 32),
    Text('Customer / User Management', style: Theme.of(context).textTheme.titleLarge),
    TextField(controller: adminSearch, decoration: const InputDecoration(labelText: 'নাম বা ফোন দিয়ে খুঁজুন', border: OutlineInputBorder()), onSubmitted: (_) => loadManagement()),
    const SizedBox(height: 8),
    DropdownButtonFormField<String>(
      value: userRoleFilter,
      decoration: const InputDecoration(labelText: 'Role Filter', border: OutlineInputBorder()),
      items: const [
        DropdownMenuItem(value: 'all', child: Text('সব User')),
        DropdownMenuItem(value: 'customer', child: Text('Customer')),
        DropdownMenuItem(value: 'rider', child: Text('Rider')),
        DropdownMenuItem(value: 'admin', child: Text('Admin')),
      ],
      onChanged: (v) { if (v != null) { userRoleFilter = v; loadManagement(); } },
    ),
    OutlinedButton.icon(onPressed: managementLoading ? null : loadManagement, icon: const Icon(Icons.search), label: const Text('User খুঁজুন')),
    ...adminUsers.map((u) => Card(child: ListTile(
      leading: const Icon(Icons.person_outline),
      title: Text(u['full_name']?.toString() ?? 'নাম নেই'),
      subtitle: Text('${u['phone'] ?? 'ফোন নেই'} · ${u['user_role']}'),
    ))),

    const Divider(height: 32),
    Text('Platform Commission Control', style: Theme.of(context).textTheme.titleLarge),
    const Text('বর্তমান কমিশন ১০%। প্রয়োজন অনুযায়ী পরিবর্তন করুন।'),
    TextField(controller: commissionPercentController, keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: const InputDecoration(labelText: 'Admin Commission (%)', border: OutlineInputBorder())),
    const SizedBox(height: 8),
    FilledButton(onPressed: loading ? null : saveCommissionPercent, child: const Text('Commission সংরক্ষণ')),
    const Divider(height: 32),
    Text('SOS Emergency Alerts', style: Theme.of(context).textTheme.titleLarge),
    Text('মোট SOS: ' + sosAlerts.length.toString()),
    ...sosAlerts.map((a) => Card(child: ListTile(
      leading: const Icon(Icons.sos, color: Colors.red),
      title: Text('${a['user_name'] ?? 'User'} · ${a['phone'] ?? ''}'),
      subtitle: Text('Status: ${a['sos_status']}\n${a['sos_message'] ?? ''}\nLocation: ${a['latitude'] ?? '—'}, ${a['longitude'] ?? '—'}'),
      isThreeLine: true,
      trailing: PopupMenuButton<String>(
        onSelected: (v) => updateSos(a['alert_id'].toString(), v),
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'acknowledged', child: Text('Acknowledged')),
          PopupMenuItem(value: 'resolved', child: Text('Resolved')),
        ],
      ),
    ))),
    const Divider(height: 32),
    Text('Notification Center', style: Theme.of(context).textTheme.titleLarge),
    TextField(controller: notificationTitleController, decoration: const InputDecoration(labelText: 'Notification Title', border: OutlineInputBorder())),
    const SizedBox(height: 8),
    TextField(controller: notificationMessageController, maxLines: 3, decoration: const InputDecoration(labelText: 'Message', border: OutlineInputBorder())),
    const SizedBox(height: 8),
    FilledButton.icon(onPressed: loading ? null : broadcastNotification, icon: const Icon(Icons.campaign), label: const Text('সব User-কে পাঠান')),
    const SizedBox(height: 8),
    TextField(controller: notificationUserIdController, decoration: const InputDecoration(labelText: 'নির্দিষ্ট User ID (ঐচ্ছিক)', border: OutlineInputBorder())),
    OutlinedButton(onPressed: loading ? null : sendUserNotification, child: const Text('নির্দিষ্ট User-কে পাঠান')),
    const Text('নোট: Admin actions backend-এর admin-only RPC দিয়ে যাচাই হয়; user list view-only।'),
  ]);
}
