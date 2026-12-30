import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:passwords/data/models/password_model.dart';
import 'package:passwords/modules/home/home_controller.dart';
import 'package:passwords/modules/home/home_view.dart';
import 'package:passwords/modules/home/widgets/password_card.dart';

class _FakeHomeController extends HomeController {
  @override
  Future<void> loadAllData() async {
    passwords.assignAll([
      for (var i = 0; i < 20; i++)
        Password(id: i, title: 'T$i', username: 'u', password: 'p', createdAt: 'x'),
    ]);
    isLoading.value = false;
  }
}

void main() {
  for (final size in [const Size(400, 800), const Size(1400, 700)]) {
    testWidgets('last card clears the add button at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(Get.reset);
      Get.put<HomeController>(_FakeHomeController());

      await tester.pumpWidget(GetMaterialApp(home: HomeView()));
      await tester.pumpAndSettle();
      final list = find.byWidgetPredicate((w) => w is ListView || w is GridView).last;
      await tester.fling(list, const Offset(0, -8000), 8000);
      await tester.pumpAndSettle();

      final lastCard = find.ancestor(of: find.text('T19'), matching: find.byType(PasswordCard));
      expect(
        tester.getBottomLeft(lastCard).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(FloatingActionButton)).dy),
      );
    });
  }
}
