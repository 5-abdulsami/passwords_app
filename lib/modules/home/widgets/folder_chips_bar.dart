import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/folder_model.dart';
import '../home_controller.dart';
import 'create_folder_dialog.dart';
import 'manage_folders_dialog.dart';

class FolderChipsBar extends StatelessWidget {
  const FolderChipsBar({super.key});

  @override
  Widget build(BuildContext context) {
    final HomeController controller = Get.find<HomeController>();

    return Obx(() {
      final _ = controller.passwords.length;
      final allFolders = [
        Folder(name: AppConstants.allFolder, createdAt: ''),
        ...controller.folders,
      ];

      return Container(
        height: 52,
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: allFolders.length + 2,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            if (index == allFolders.length) {
              return ActionChip(
                avatar: const Icon(Icons.add, size: 18, color: AppColors.textPrimary),
                label: const Text('New Folder'),
                onPressed: () => Get.dialog(const CreateFolderDialog()),
              );
            }

            if (index == allFolders.length + 1) {
              return ActionChip(
                avatar: const Icon(Icons.folder_copy_outlined, size: 18, color: AppColors.textSecondary),
                label: const Text('Manage'),
                onPressed: () => Get.dialog(const ManageFoldersDialog()),
              );
            }

            final folder = allFolders[index];
            final isSelected =
                controller.selectedFolder.value.toLowerCase() == folder.name.toLowerCase();
            final count = controller.getCountForFolder(folder.name);
            final isDeletable =
                folder.name != AppConstants.allFolder && folder.name != AppConstants.defaultFolder;

            return GestureDetector(
              onLongPress: isDeletable ? () => _confirmDeleteFolder(controller, folder) : null,
              child: FilterChip(
                avatar: Icon(
                  folder.name == AppConstants.allFolder ? Icons.apps : Icons.folder_outlined,
                  size: 16,
                  color: isSelected ? Colors.black : AppColors.textSecondary,
                ),
                label: Text('${folder.name} ($count)'),
                selected: isSelected,
                selectedColor: AppColors.primary,
                onSelected: (_) {
                  controller.selectedFolder.value = folder.name;
                },
              ),
            );
          },
        ),
      );
    });
  }

  void _confirmDeleteFolder(HomeController controller, Folder folder) {
    if (folder.name == AppConstants.defaultFolder || folder.name == AppConstants.allFolder) return;

    Get.defaultDialog(
      title: "Remove Folder",
      middleText:
          "Are you sure you want to remove folder '${folder.name}'?\n\nPasswords in this folder will be moved to '${AppConstants.defaultFolder}'.",
      textConfirm: "Remove",
      textCancel: "Cancel",
      cancelTextColor: AppColors.textPrimary,
      confirmTextColor: AppColors.textPrimary,
      buttonColor: AppColors.deleteRed,
      onConfirm: () async {
        await controller.deleteFolder(folder);
        Get.back();
      },
    );
  }
}
