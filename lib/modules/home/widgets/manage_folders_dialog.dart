import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../home_controller.dart';
import '../../../data/models/folder_model.dart';

class ManageFoldersDialog extends StatelessWidget {
  const ManageFoldersDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final HomeController controller = Get.find<HomeController>();

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.folder_special, color: Color(0xFFBB86FC)),
          SizedBox(width: 10),
          Text('Manage Folders'),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Obx(() {
          final customFolders = controller.folders.where((f) => f.name != 'General').toList();

          if (customFolders.isEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24.0),
              child: Text(
                'No custom folders created yet.\nDefault "General" folder cannot be removed.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
            );
          }

          return ListView.separated(
            shrinkWrap: true,
            itemCount: customFolders.length,
            separatorBuilder: (_, _) => const Divider(height: 1, color: Colors.white10),
            itemBuilder: (context, index) {
              final folder = customFolders[index];
              final passwordCount = controller.getCountForFolder(folder.name);

              return ListTile(
                leading: const Icon(Icons.folder_outlined, color: Color(0xFFBB86FC)),
                title: Text(
                  folder.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '$passwordCount password${passwordCount == 1 ? '' : 's'}',
                  style: const TextStyle(fontSize: 12, color: Colors.white54),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  tooltip: 'Remove Folder',
                  onPressed: () => _confirmDelete(context, controller, folder),
                ),
              );
            },
          );
        }),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text('Close'),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, HomeController controller, Folder folder) {
    Get.defaultDialog(
      title: "Remove Folder",
      middleText:
          "Are you sure you want to remove folder '${folder.name}'?\n\nPasswords in this folder will move to 'General'.",
      textConfirm: "Remove",
      textCancel: "Cancel",
      cancelTextColor: Colors.white,
      confirmTextColor: Colors.white,
      buttonColor: Colors.redAccent,
      onConfirm: () async {
        await controller.deleteFolder(folder);
        Get.back();
      },
    );
  }
}
