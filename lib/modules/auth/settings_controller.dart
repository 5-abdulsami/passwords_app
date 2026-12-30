import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../data/services/backup_crypto.dart';
import '../../data/services/backup_service.dart';
import '../home/home_controller.dart';
import 'auth_controller.dart';
import 'widgets/backup_password_dialog.dart';
import 'widgets/change_password_dialog.dart';

class SettingsController extends GetxController {
  final AuthController authController = Get.find();
  final BackupService _backupService = BackupService();

  Future<void> changeMasterPassword() async {
    final changed = await Get.dialog<bool>(const ChangePasswordDialog());
    if (changed == true) {
      Get.snackbar('Success', 'Master password changed');
    }
  }

  Future<void> backupData() async {
    final password = await Get.dialog<String>(
      const BackupPasswordDialog(isNew: true),
    );
    if (password == null) return;

    try {
      final bytes = await _withProgress(
        'Encrypting backup...',
        () => _backupService.createEncryptedBackup(password),
      );
      final path = await _backupService.saveBackupFile(bytes);
      if (path != null) {
        Get.snackbar('Success', 'Encrypted backup saved to $path');
      }
    } catch (e) {
      debugPrint('Backup error: $e');
      Get.snackbar('Error', 'Failed to create backup');
    }
  }

  Future<void> restoreData() async {
    try {
      final fileBytes = await _backupService.pickBackupFile();
      if (fileBytes == null) return;

      final wasEncrypted = BackupCrypto.isEncrypted(fileBytes);
      final jsonBytes = wasEncrypted ? await _unlock(fileBytes) : fileBytes;
      if (jsonBytes == null) return;

      final data = BackupService.parseBackup(jsonBytes);
      final added = await _backupService.importBackup(data);
      if (Get.isRegistered<HomeController>()) {
        await Get.find<HomeController>().loadAllData();
      }

      final skipped = data.passwords.length - added;
      var message = '$added passwords restored';
      if (skipped > 0) message += ', $skipped already in the app';
      if (!wasEncrypted) {
        message += '.\nThat file is not encrypted. Make a new backup, check '
            'that it restores, then delete the old file.';
      }
      Get.snackbar(
        'Success',
        message,
        duration: Duration(seconds: wasEncrypted ? 3 : 8),
      );
    } catch (e) {
      debugPrint('Restore error: $e');
      Get.snackbar(
        'Error',
        'This file is not a valid backup. Nothing was changed.',
      );
    }
  }

  /// Asks for the backup password until it is right. Null if cancelled.
  Future<Uint8List?> _unlock(Uint8List fileBytes) async {
    String? errorText;
    while (true) {
      final password = await Get.dialog<String>(
        BackupPasswordDialog(isNew: false, errorText: errorText),
      );
      if (password == null) return null;
      try {
        return await _withProgress(
          'Decrypting backup...',
          () => _backupService.decryptBackup(fileBytes, password),
        );
      } on BackupDecryptionException {
        errorText = 'Wrong password, or the file is damaged';
      }
    }
  }

  Future<T> _withProgress<T>(String message, Future<T> Function() task) async {
    Get.dialog(
      PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 24),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
    try {
      return await task();
    } finally {
      // Not Get.back(), which would close an open snackbar instead.
      Get.key.currentState?.pop();
    }
  }

  void toggleFingerprint(bool val) {
    authController.toggleFingerprint(val);
  }
}
