import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import '../db/database_helper.dart';
import '../models/password_model.dart';
import '../models/folder_model.dart';

class BackupService {
  Future<String?> exportPasswords() async {
    try {
      final passwords = await DatabaseHelper.instance.readAllPasswords();
      final folders = await DatabaseHelper.instance.readAllFolders();

      final exportData = {
        'version': 2,
        'passwords': passwords.map((p) => p.toJson()).toList(),
        'folders': folders.map((f) => f.toJson()).toList(),
      };

      final jsonString = jsonEncode(exportData);
      final bytes = utf8.encode(jsonString);

      String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Backup',
        fileName: 'passwords_backup.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: bytes,
      );

      return outputFile;
    } catch (e) {
      debugPrint('Export error: $e');
      rethrow;
    }
  }

  Future<bool> importPasswords() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final jsonString = await file.readAsString();
        final dynamic decoded = jsonDecode(jsonString);

        if (decoded is Map<String, dynamic> && decoded.containsKey('passwords')) {
          // New version format with folders & passwords
          if (decoded.containsKey('folders')) {
            final List<dynamic> foldersList = decoded['folders'];
            for (var fJson in foldersList) {
              final folder = Folder.fromJson(fJson);
              folder.id = null;
              await DatabaseHelper.instance.createFolder(folder);
            }
          }

          final List<dynamic> jsonList = decoded['passwords'];
          for (var json in jsonList) {
            final password = Password.fromJson(json);
            password.id = null;
            await DatabaseHelper.instance.create(password);
          }
        } else if (decoded is List<dynamic>) {
          // Legacy format (flat list of passwords)
          for (var json in decoded) {
            final password = Password.fromJson(json);
            password.id = null;
            await DatabaseHelper.instance.create(password);
          }
        }
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Import error: $e');
      return false;
    }
  }

  Future<bool> requestPermission() async {
    var status = await Permission.storage.status;
    if (!status.isGranted) {
      status = await Permission.storage.request();
    }
    return status.isGranted;
  }
}
