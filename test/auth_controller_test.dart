import 'package:flutter_test/flutter_test.dart';
import 'package:passwords/modules/auth/auth_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'app_password': 'old'}));

  Future<void> fail(int times) async {
    for (var i = 0; i < times; i++) {
      // A new controller each time, as after an app restart.
      expect(await AuthController().loginWithPassword('nope'), isNotNull);
    }
  }

  test('the fifth wrong attempt locks out even the right password', () async {
    await fail(5);
    expect(await AuthController().loginWithPassword('old'), contains('30 min'));
  });

  test('a correct password after four wrong ones resets the count', () async {
    await fail(4);
    expect(await AuthController().loginWithPassword('old'), isNull);
    await fail(4);
    expect(await AuthController().loginWithPassword('old'), isNull);
  });

  test('the lock expires and gives five new attempts', () async {
    await fail(5);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('password_locked_until', DateTime.now().millisecondsSinceEpoch - 1);
    await fail(4);
    expect(await AuthController().loginWithPassword('old'), isNull);
  });

  test('changing the password needs the current one and shares the limit', () async {
    final auth = AuthController();
    expect(await auth.changeMasterPassword('nope', 'new'), contains('4 attempts left'));
    expect(await auth.loginWithPassword('new'), contains('3 attempts left'));
    expect(await auth.changeMasterPassword('old', 'new'), isNull);
    expect(await auth.loginWithPassword('old'), isNotNull);
    expect(await auth.loginWithPassword('new'), isNull);
  });
}
