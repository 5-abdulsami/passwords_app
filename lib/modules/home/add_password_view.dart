import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/unfocus_wrapper.dart';
import '../../data/models/password_model.dart';
import 'home_controller.dart';
import 'password_form_controller.dart';
import 'widgets/create_folder_dialog.dart';

class AddPasswordView extends StatefulWidget {
  final Password? password;
  final String? initialFolder;

  const AddPasswordView({
    super.key,
    this.password,
    this.initialFolder,
  });

  @override
  State<AddPasswordView> createState() => _AddPasswordViewState();
}

class _AddPasswordViewState extends State<AddPasswordView> {
  late final PasswordFormController formController;
  final HomeController homeController = Get.find<HomeController>();

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<PasswordFormController>()) {
      formController = Get.find<PasswordFormController>();
    } else {
      formController = Get.put(PasswordFormController());
    }
    formController.initializeData(widget.password, defaultFolder: widget.initialFolder);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = formController.isEditMode;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Password' : 'Add Password'),
      ),
      body: UnfocusWrapper(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: formController.titleController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Title / Website / App Name',
                  hintText: 'e.g. Google, GitHub, Netflix',
                  prefixIcon: Icon(Icons.title),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: formController.usernameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Username / Email / Login ID',
                  hintText: 'user@example.com',
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 20),
              Obx(() => TextField(
                    controller: formController.passwordController,
                    obscureText: !formController.isPasswordVisible.value,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.vpn_key),
                      suffixIcon: IconButton(
                        icon: Icon(
                          formController.isPasswordVisible.value
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: formController.togglePasswordVisibility,
                      ),
                    ),
                  )),
              const SizedBox(height: 20),
              Obx(() {
                final currentFolder = formController.selectedFolder.value;
                final availableFolders = homeController.folders.map((f) => f.name).toList();

                if (!availableFolders.contains(currentFolder)) {
                  availableFolders.add(currentFolder);
                }

                return Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: availableFolders.contains(currentFolder)
                            ? currentFolder
                            : AppConstants.defaultFolder,
                        decoration: const InputDecoration(
                          labelText: 'Folder / Category',
                          prefixIcon: Icon(Icons.folder_special),
                        ),
                        items: availableFolders.map((folderName) {
                          return DropdownMenuItem<String>(
                            value: folderName,
                            child: Text(folderName),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            formController.selectedFolder.value = val;
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Add Custom Folder',
                      icon: const Icon(Icons.create_new_folder),
                      onPressed: () async {
                        await Get.dialog(const CreateFolderDialog());
                      },
                    ),
                  ],
                );
              }),
              const SizedBox(height: 36),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  icon: Icon(isEdit ? Icons.save : Icons.check, color: Colors.black),
                  label: Text(
                    isEdit ? 'Save Changes' : 'Save Password',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  onPressed: () async {
                    final success = await formController.savePassword();
                    if (success) {
                      Get.back();
                      Get.snackbar(
                        'Success',
                        isEdit ? 'Password updated successfully' : 'Password saved successfully',
                        snackPosition: SnackPosition.BOTTOM,
                        backgroundColor: AppColors.successGreen,
                        colorText: AppColors.textPrimary,
                        margin: const EdgeInsets.all(16),
                        duration: const Duration(seconds: AppConstants.snackbarDurationSeconds),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
