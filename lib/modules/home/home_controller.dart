import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../data/db/database_helper.dart';
import '../../data/models/password_model.dart';
import '../../data/models/folder_model.dart';

class HomeController extends GetxController {
  var passwords = <Password>[].obs;
  var folders = <Folder>[].obs;
  var selectedFolder = 'All'.obs;
  var searchQuery = ''.obs;
  var isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadAllData();
  }

  Future<void> loadAllData() async {
    try {
      isLoading.value = true;
      await fetchFolders();
      await fetchPasswords();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchFolders() async {
    final result = await DatabaseHelper.instance.readAllFolders();
    folders.assignAll(result);
    folders.refresh();
  }

  Future<void> fetchPasswords() async {
    final result = await DatabaseHelper.instance.readAllPasswords();
    passwords.assignAll(result);
    passwords.refresh();
  }

  List<Password> get filteredPasswords {
    return passwords.where((p) {
      final matchesFolder = selectedFolder.value == 'All' ||
          p.folder.toLowerCase() == selectedFolder.value.toLowerCase();
      final query = searchQuery.value.trim().toLowerCase();
      final matchesSearch = query.isEmpty ||
          p.title.toLowerCase().contains(query) ||
          p.username.toLowerCase().contains(query) ||
          p.folder.toLowerCase().contains(query);
      return matchesFolder && matchesSearch;
    }).toList();
  }

  int getCountForFolder(String folderName) {
    if (folderName == 'All') return passwords.length;
    return passwords.where((p) => p.folder.toLowerCase() == folderName.toLowerCase()).length;
  }

  Future<void> addPassword(Password password) async {
    await DatabaseHelper.instance.create(password);
    await fetchPasswords();
    await fetchFolders();
  }

  Future<void> updatePassword(Password password) async {
    await DatabaseHelper.instance.update(password);
    await fetchPasswords();
    await fetchFolders();
  }

  Future<void> deletePassword(int id) async {
    await DatabaseHelper.instance.delete(id);
    await fetchPasswords();
    await fetchFolders();
  }

  Future<bool> addFolder(String name) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return false;

    // Check duplicate
    final exists = folders.any((f) => f.name.toLowerCase() == trimmedName.toLowerCase());
    if (exists) {
      Get.snackbar(
        'Folder Exists',
        'A folder with this name already exists',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orangeAccent,
        colorText: Colors.white,
      );
      return false;
    }

    final newFolder = Folder(
      name: trimmedName,
      createdAt: DateTime.now().toIso8601String(),
    );

    await DatabaseHelper.instance.createFolder(newFolder);
    await fetchFolders();
    selectedFolder.value = trimmedName;
    return true;
  }

  Future<void> deleteFolder(Folder folder) async {
    if (folder.name == 'General') {
      Get.snackbar(
        'Cannot Delete',
        'The General folder cannot be deleted',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    await DatabaseHelper.instance.deleteFolder(folder.id!, folder.name);
    if (selectedFolder.value == folder.name) {
      selectedFolder.value = 'All';
    }
    await fetchFolders();
    await fetchPasswords();
  }
}
