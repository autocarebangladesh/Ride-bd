import 'package:supabase_flutter/supabase_flutter.dart';

class RideApi {
  static final _db = Supabase.instance.client;

  static Future<String> createRide({
    required String vehicleType,
    required String pickup,
    required String destination,
    required double pickupLat,
    required double pickupLng,
    required double destinationLat,
    required double destinationLng,
  }) async {
    final result = await _db.rpc('rbd_create_ride', params: {
      'p_vehicle_type': vehicleType,
      'p_pickup_address': pickup,
      'p_destination_address': destination,
      'p_pickup_lat': pickupLat,
      'p_pickup_lng': pickupLng,
      'p_destination_lat': destinationLat,
      'p_destination_lng': destinationLng,
      'p_payment_method': 'cash',
    });
    return result.toString();
  }

  static Future<void> setRiderOnline(bool online) async {
    await _db.rpc('rbd_set_rider_online', params: {'p_online': online});
  }

  static Future<void> acceptRide(String rideId) async {
    await _db.rpc('rbd_accept_ride', params: {'p_ride_id': rideId});
  }

  static Future<void> updateRideStatus(String rideId, String status) async {
    await _db.rpc('rbd_update_ride_status', params: {
      'p_ride_id': rideId,
      'p_new_status': status,
    });
  }

  static Future<dynamic> commissionSummary() =>
      _db.rpc('rbd_my_commission_summary');

  static Future<String> submitCommission({
    required double amount,
    required String method,
    String? reference,
  }) async {
    final result = await _db.rpc('rbd_submit_commission_remittance', params: {
      'p_amount': amount,
      'p_payment_method': method,
      'p_transaction_reference': reference,
    });
    return result.toString();
  }

  static Future<dynamic> adminSummary() =>
      _db.rpc('rbd_admin_dashboard_summary');
}
