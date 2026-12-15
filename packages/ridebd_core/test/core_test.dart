import 'package:flutter_test/flutter_test.dart';
import 'package:ridebd_core/ridebd_core.dart';
void main() {
  test('Ride BD theme is Material 3', () {
    expect(RideBdCore.theme().useMaterial3, isTrue);
  });
}
