import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../data/models/password_model.dart';
import 'home_controller.dart';

class PasswordFormController extends GetxController {
  final HomeController homeController = Get.find<HomeController>();

  final titleController = TextEditingController();
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();

  final selectedFolder = 'General'.obs;
  final isPasswordVisible = false.obs;

  bool isEditMode = false;
  Password? existingPassword;

  void initializeData(Password? password, {String? defaultFolder}) {
    if (password != null) {
      isEditMode = true;
      existingPassword = password;
      titleController.text = password.title;
      usernameController.text = password.username;
      passwordController.text = password.password;
      selectedFolder.value = password.folder;
    } else {
      isEditMode = false;
      existingPassword = null;
      titleController.clear();
      usernameController.clear();
      passwordController.clear();
      if (defaultFolder != null && defaultFolder != 'All') {
        selectedFolder.value = defaultFolder;
      } else {
        selectedFolder.value = 'General';
      }
    }
  }

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  Future<bool> savePassword() async {
    final title = titleController.text.trim();
    final username = usernameController.text.trim();
    final password = passwordController.text;

    if (title.isEmpty || username.isEmpty || password.isEmpty) {
      Get.snackbar(
        'Validation Error',
        'Please fill in all required fields',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
      );
      return false;
    }

    if (isEditMode && existingPassword != null) {
      final updated = existingPassword!.copyWith(
        title: title,
        username: username,
        password: password,
        folder: selectedFolder.value,
      );
      await homeController.updatePassword(updated);
    } else {
      final newPassword = Password(
        title: title,
        username: username,
        password: password,
        folder: selectedFolder.value,
        createdAt: DateTime.now().toIso8601String(),
      );
      await homeController.addPassword(newPassword);
    }

    return true;
  }

  @override
  void onClose() {
    titleController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
