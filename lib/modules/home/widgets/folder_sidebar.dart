import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/folder_model.dart';
import '../home_controller.dart';
import 'create_folder_dialog.dart';
import 'manage_folders_dialog.dart';

class FolderSidebar extends StatelessWidget {
  const FolderSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final HomeController controller = Get.find<HomeController>();

    return Container(
      width: 250,
      color: AppColors.sidebarBackground,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'FOLDERS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: AppColors.textMuted,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.folder_copy_outlined, size: 20),
                      tooltip: 'Manage Folders',
                      onPressed: () => Get.dialog(const ManageFoldersDialog()),
                    ),
                    IconButton(
                      icon: const Icon(Icons.create_new_folder, size: 20),
                      tooltip: 'New Folder',
                      onPressed: () => Get.dialog(const CreateFolderDialog()),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Obx(() {
              final _ = controller.passwords.length;
              final allFoldersList = [
                Folder(name: AppConstants.allFolder, createdAt: ''),
                ...controller.folders,
              ];

              return ListView.builder(
                itemCount: allFoldersList.length,
                itemBuilder: (context, index) {
                  final folder = allFoldersList[index];
                  final isSelected =
                      controller.selectedFolder.value.toLowerCase() == folder.name.toLowerCase();
                  final count = controller.getCountForFolder(folder.name);
                  final isDeletable =
                      folder.name != AppConstants.allFolder && folder.name != AppConstants.defaultFolder;

                  return ListTile(
                    selected: isSelected,
                    selectedTileColor: AppColors.primary.withValues(alpha: 0.15),
                    leading: Icon(
                      folder.name == AppConstants.allFolder ? Icons.apps : Icons.folder_outlined,
                      color: isSelected ? AppColors.primary : AppColors.textMuted,
                    ),
                    title: Text(
                      folder.name,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? AppColors.primary : AppColors.textPrimary,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary : Colors.white10,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 12,
                              color: isSelected ? Colors.black : AppColors.textSecondary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (isDeletable) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.deleteRed),
                            tooltip: 'Delete Folder',
                            onPressed: () => _confirmDeleteFolder(controller, folder),
                          ),
                        ],
                      ],
                    ),
                    onTap: () {
                      controller.selectedFolder.value = folder.name;
                    },
                    onLongPress: isDeletable ? () => _confirmDeleteFolder(controller, folder) : null,
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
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
