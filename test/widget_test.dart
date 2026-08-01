import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:passwords/main.dart';
import 'package:passwords/modules/auth/auth_controller.dart';

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    Get.put(AuthController());
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(MyApp), findsOneWidget);
  });
}
