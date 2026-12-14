import 'package:flutter_test/flutter_test.dart';
import 'package:ride_bd_driver/driver_app.dart';
void main() {
  testWidgets('Driver app renders branded shell', (tester) async {
    await tester.pumpWidget(const DriverApp(startupError: StateError('test config')));
    expect(find.textContaining('Configuration error'), findsOneWidget);
  });
}
