import 'package:flutter_test/flutter_test.dart';
import 'package:ride_bd_admin/admin_app.dart';
void main() {
  testWidgets('Admin app renders branded shell', (tester) async {
    await tester.pumpWidget(const AdminApp(startupError: StateError('test config')));
    expect(find.textContaining('Configuration error'), findsOneWidget);
  });
}
