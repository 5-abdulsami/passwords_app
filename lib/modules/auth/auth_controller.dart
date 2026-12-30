import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthController extends GetxController {
  static const int maxPasswordAttempts = 5;
  static const Duration lockDuration = Duration(minutes: 30);

  static const String _failedAttemptsKey = 'failed_password_attempts';
  static const String _lockedUntilKey = 'password_locked_until';

  final LocalAuthentication auth = LocalAuthentication();
  var isFingerprintEnabled = false.obs;
  var hasPasswordSet = false.obs;
  var isAuthenticated = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    isFingerprintEnabled.value = prefs.getBool('use_fingerprint') ?? false;
    hasPasswordSet.value = prefs.getString('app_password') != null;
  }

  Future<bool> authenticateWithBiometrics() async {
    try {
      final bool canAuthenticateWithBiometrics = await auth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await auth.isDeviceSupported();

      if (!canAuthenticate) return false;

      final bool didAuthenticate = await auth.authenticate(
        localizedReason: 'Scan your fingerprint to authenticate',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );

      if (didAuthenticate) {
        await _resetFailedAttempts(await SharedPreferences.getInstance());
        isAuthenticated.value = true;
      }
      return didAuthenticate;
    } on LocalAuthException catch (e) {
      debugPrint(e.toString());
      // The app sets no fingerprint limit, but the phone itself does.
      if (e.code == LocalAuthExceptionCode.temporaryLockout) {
        Get.snackbar(
          'Fingerprint paused by your phone',
          'Wait about 30 seconds and try again',
        );
      } else if (e.code == LocalAuthExceptionCode.biometricLockout) {
        Get.snackbar(
          'Fingerprint paused by your phone',
          'Lock your phone and unlock it with its PIN, then try again',
        );
      }
      return false;
    } catch (e) {
      debugPrint(e.toString());
      return false;
    }
  }

  /// Returns null on success, otherwise a message to show the user.
  Future<String?> loginWithPassword(String inputPassword) async {
    final error = await _verifyMasterPassword(inputPassword);
    if (error == null) isAuthenticated.value = true;
    return error;
  }

  /// Returns null on success, otherwise a message to show the user.
  Future<String?> changeMasterPassword(String current, String updated) async {
    final error = await _verifyMasterPassword(current);
    if (error == null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_password', updated);
    }
    return error;
  }

  /// Checks the master password and counts wrong attempts. The count is stored
  /// on disk, so restarting the app does not reset it.
  Future<String?> _verifyMasterPassword(String input) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;

    final lockedUntil = prefs.getInt(_lockedUntilKey);
    if (lockedUntil != null) {
      if (now < lockedUntil) {
        // Capped in case the device clock was moved back during the lock.
        final remaining = min(lockedUntil - now, lockDuration.inMilliseconds);
        await prefs.setInt(_lockedUntilKey, now + remaining);
        return _lockedMessage(Duration(milliseconds: remaining));
      }
      await _resetFailedAttempts(prefs);
    }

    if (prefs.getString('app_password') == input) {
      await _resetFailedAttempts(prefs);
      return null;
    }

    final failed = (prefs.getInt(_failedAttemptsKey) ?? 0) + 1;
    await prefs.setInt(_failedAttemptsKey, failed);
    if (failed >= maxPasswordAttempts) {
      await prefs.setInt(_lockedUntilKey, now + lockDuration.inMilliseconds);
      return _lockedMessage(lockDuration);
    }
    final left = maxPasswordAttempts - failed;
    return 'Incorrect password. $left ${left == 1 ? 'attempt' : 'attempts'} left';
  }

  String _lockedMessage(Duration remaining) {
    final minutes = (remaining.inSeconds / 60).ceil();
    final wait = 'Too many wrong attempts. Try again in $minutes min';
    return isFingerprintEnabled.value ? '$wait, or sign in with fingerprint' : wait;
  }

  Future<void> _resetFailedAttempts(SharedPreferences prefs) async {
    await prefs.remove(_failedAttemptsKey);
    await prefs.remove(_lockedUntilKey);
  }

  Future<void> setAppPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_password', password);
    hasPasswordSet.value = true;
    isAuthenticated.value = true; // Auto login after set
  }

  Future<void> toggleFingerprint(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('use_fingerprint', value);
    isFingerprintEnabled.value = value;
  }

  void logout() {
    isAuthenticated.value = false;
  }
}
