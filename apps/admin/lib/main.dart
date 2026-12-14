import 'package:flutter/material.dart';
import 'package:ridebd_core/ridebd_core.dart';
import 'admin_app.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Object? error;
  try { await RideBdCore.initialize(); } catch (e) { error = e; }
  runApp(AdminApp(startupError: error));
}
