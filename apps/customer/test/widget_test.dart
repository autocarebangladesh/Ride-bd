import 'package:flutter_test/flutter_test.dart';
import 'package:ride_bd_customer/customer_app.dart';
void main() {
  testWidgets('Customer app renders branded shell', (tester) async {
    await tester.pumpWidget(const CustomerApp(startupError: StateError('test config')));
    expect(find.textContaining('Ride BD configuration error'), findsOneWidget);
  });
}
