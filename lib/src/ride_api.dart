import 'package:supabase_flutter/supabase_flutter.dart';

class RideApi {
  static final _db = Supabase.instance.client;

  static Future<Map<String, dynamic>> createRide({
    required String vehicleType,
    required String pickup,
    required String destination,
    required double pickupLat,
    required double pickupLng,
    required double destinationLat,
    required double destinationLng,
    String? promoCode,
  }) async {
    final response = await _db.functions.invoke('create-ride', body: {
      'vehicle_type': vehicleType,
      'pickup_address': pickup,
      'destination_address': destination,
      'pickup_lat': pickupLat,
      'pickup_lng': pickupLng,
      'destination_lat': destinationLat,
      'destination_lng': destinationLng,
      'promo_code': promoCode?.trim(),
    });
    if (response.status < 200 || response.status >= 300) {
      throw Exception('Booking service failed: ${response.data}');
    }
    return Map<String, dynamic>.from(response.data as Map);
  }

  static Future<void> updateRiderLocation(double lat, double lng) async {
    await _db.rpc('rbd_update_rider_location', params: {'p_lat': lat, 'p_lng': lng});
  }

  static Future<List<dynamic>> availableRides() async {
    final data = await _db.rpc('rbd_rider_available_rides');
    return List<dynamic>.from(data as List);
  }

  static Future<List<dynamic>> riderRideHistory() async =>
      List<dynamic>.from(await _db.rpc('rbd_rider_ride_history_v1') as List);

  static Future<List<dynamic>> trackRide(String rideId) async {
    final data = await _db.rpc('rbd_customer_track_ride_v2', params: {'p_ride_id': rideId});
    return List<dynamic>.from(data as List);
  }

  static Future<List<dynamic>> customerRideHistory() async =>
      List<dynamic>.from(await _db.rpc('rbd_customer_ride_history_v1') as List);

  static Future<void> cancelRide(String rideId) async {
    await _db.rpc('rbd_cancel_ride', params: {'p_ride_id': rideId});
    await _notifyRideEvent(rideId, 'cancelled');
  }

  static Future<String> sendSos({
    String? rideId,
    required double latitude,
    required double longitude,
    String? message,
  }) async {
    final result = await _db.rpc('rbd_send_sos_v1', params: {
      'p_ride_id': rideId,
      'p_latitude': latitude,
      'p_longitude': longitude,
      'p_message': message,
    });
    return result.toString();
  }


  static Future<void> setRiderOnline(bool online) async {
    await _db.rpc('rbd_set_rider_online', params: {'p_online': online});
  }

  static Future<void> acceptRide(String rideId) async {
    await _db.rpc('rbd_accept_ride', params: {'p_ride_id': rideId});
    await _notifyRideEvent(rideId, 'accepted');
  }

  static Future<void> updateRideStatus(String rideId, String status) async {
    await _db.rpc('rbd_update_ride_status', params: {
      'p_ride_id': rideId,
      'p_new_status': status,
    });
    await _notifyRideEvent(rideId, status);
  }

  static Future<void> _notifyRideEvent(String rideId, String event) async {
    // Push delivery is best-effort; a notification outage must not undo a ride action.
    try {
      await _db.functions.invoke('notify-ride-event', body: {
        'ride_id': rideId,
        'event': event,
      });
    } catch (_) {
      // The in-app ride state remains authoritative.
    }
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

  static Future<List<dynamic>> adminRiders() async =>
      List<dynamic>.from(await _db.rpc('rbd_admin_get_riders') as List);

  static Future<List<dynamic>> adminUsers({String? role, String? search}) async =>
      List<dynamic>.from(await _db.rpc('rbd_admin_get_users', params: {
        'p_role': role,
        'p_search': search,
      }) as List);

  static Future<List<dynamic>> adminPendingVehicles() async =>
      List<dynamic>.from(await _db.rpc('rbd_admin_pending_vehicles_v2') as List);

  static Future<void> adminReviewVehicle(String id, String decision) async {
    await _db.rpc('rbd_admin_review_vehicle', params: {
      'p_vehicle_id': id, 'p_decision': decision,
    });
  }

  static Future<List<dynamic>> adminRemittances() async =>
      List<dynamic>.from(await _db.rpc('rbd_admin_commission_remittances') as List);

  static Future<void> adminReviewRemittance(String id, String decision) async {
    await _db.rpc('rbd_admin_review_commission_remittance', params: {
      'p_remittance_id': id, 'p_decision': decision,
    });
  }

  static Future<List<dynamic>> adminPendingPayments() async =>
      List<dynamic>.from(await _db.rpc('rbd_admin_pending_payments_v1') as List);

  static Future<void> adminVerifyPayment(String id, String decision, {String? reference}) async {
    await _db.rpc('rbd_admin_verify_payment', params: {
      'p_payment_id': id,
      'p_decision': decision,
      'p_transaction_reference': reference,
    });
  }

  static Future<void> adminSetCommission(double percent) async {
    await _db.rpc('rbd_admin_set_commission', params: {'p_percent': percent});
  }

  static Future<List<dynamic>> adminPromoCodes() async =>
      List<dynamic>.from(await _db.rpc('rbd_admin_list_promo_codes') as List);

  static Future<String> adminUpsertPromoCode({
    required String code,
    required String discountType,
    required double discountValue,
    required double minimumFare,
    double? maxDiscount,
    int? usageLimit,
    bool isActive = true,
  }) async {
    final result = await _db.rpc('rbd_admin_upsert_promo_code', params: {
      'p_code': code,
      'p_discount_type': discountType,
      'p_discount_value': discountValue,
      'p_max_discount': maxDiscount,
      'p_minimum_fare': minimumFare,
      'p_usage_limit': usageLimit,
      'p_per_user_limit': 1,
      'p_starts_at': null,
      'p_ends_at': null,
      'p_is_active': isActive,
    });
    return result.toString();
  }

  static Future<List<dynamic>> adminSosAlerts() async =>
      List<dynamic>.from(await _db.rpc('rbd_admin_sos_list_v1') as List);

  static Future<void> adminUpdateSos(String id, String status) async {
    await _db.rpc('rbd_admin_update_sos_v1', params: {
      'p_alert_id': id, 'p_status': status,
    });
  }

  static Future<int> adminBroadcastNotification(String title, String message) async {
    final result = await _db.rpc('rbd_admin_broadcast_notification', params: {
      'p_title': title, 'p_message': message,
    });
    return (result as num).toInt();
  }
  
  static Future<List<dynamic>> myNotifications() async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Login required');
    final rows = await _db.from('rbd_notifications')
        .select('id,title,message,is_read,created_at')
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(50);
    return List<dynamic>.from(rows);
  }

  static Future<void> markNotificationRead(String id) async {
    final userId = _db.auth.currentUser?.id;
    if (userId == null) throw Exception('Login required');
    await _db.from('rbd_notifications')
        .update({'is_read': true})
        .eq('id', id)
        .eq('user_id', userId);
  }

  static Future<String> adminSendNotification(String userId, String title, String message) async {
    final result = await _db.rpc('rbd_admin_send_notification', params: {
      'p_user_id': userId, 'p_title': title, 'p_message': message,
    });
    return result.toString();
  }

  static Future<List<dynamic>> mySavedPlaces() async =>
      List<dynamic>.from(await _db.from('rbd_saved_places')
          .select('id,label,address,latitude,longitude,created_at')
          .order('created_at', ascending: false).limit(20));

  static Future<void> savePlace({
    required String label,
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Login required');
    await _db.from('rbd_saved_places').insert({
      'user_id': user.id,
      'label': label.trim(),
      'address': address.trim(),
      'latitude': latitude,
      'longitude': longitude,
    });
  }

  static Future<void> deleteSavedPlace(String id) async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Login required');
    await _db.from('rbd_saved_places').delete()
        .eq('id', id).eq('user_id', user.id);
  }

  static Future<dynamic> adminSummary() =>
      _db.rpc('rbd_admin_dashboard_summary');

  static Future<List<dynamic>> publicFares() async {
    final data = await _db.rpc('rbd_get_public_fares');
    return List<dynamic>.from(data as List);
  }

  static Future<List<dynamic>> adminFares() async {
    final data = await _db.rpc('rbd_admin_get_fares_v2');
    return List<dynamic>.from(data as List);
  }

  static Future<void> updateFare({
    required String vehicleType,
    required double baseFare,
    required double perKm,
    required double perMinute,
    required double minimumFare,
  }) async {
    await _db.rpc('rbd_admin_update_fare_v2', params: {
      'p_vehicle_type': vehicleType,
      'p_base_fare': baseFare,
      'p_per_km': perKm,
      'p_per_minute': perMinute,
      'p_minimum_fare': minimumFare,
    });
  }
}
