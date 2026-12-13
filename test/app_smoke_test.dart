import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_bd/src/app.dart';

void main() {
  testWidgets('shows setup guidance when Supabase configuration is missing',
      (tester) async {
    await tester.pumpWidget(const RideBdApp(configurationMissing: true));

    expect(find.textContaining('Ride BD সেটআপ বাকি'), findsOneWidget);
  });

  testWidgets('renders the Ride BD brand mark', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: RideBdBrandMark())),
      ),
    );

    expect(find.byIcon(Icons.route_rounded), findsOneWidget);
    expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
    expect(find.byIcon(Icons.directions_car_filled_rounded), findsOneWidget);
  });
}
