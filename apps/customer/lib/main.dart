import 'package:flutter/material.dart';
import 'package:ridebd_core/ridebd_core.dart';
import 'customer_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Object? startupError;
  try { await RideBdCore.initialize(); } catch (e) { startupError = e; }
  runApp(CustomerApp(startupError: startupError));
}
