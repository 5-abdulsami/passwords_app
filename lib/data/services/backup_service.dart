import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import '../db/database_helper.dart';
import '../models/password_model.dart';
import '../models/folder_model.dart';
import 'backup_crypto.dart';

class BackupData {
  final List<Password> passwords;
  final List<Folder> folders;

  const BackupData({required this.passwords, required this.folders});
}

class BackupService {
  /// Reads all data and returns it as an encrypted backup file.
  Future<Uint8List> createEncryptedBackup(String password) async {
    final passwords = await DatabaseHelper.instance.readAllPasswords();
    final folders = await DatabaseHelper.instance.readAllFolders();

    final plaintext = utf8.encode(jsonEncode({
      'version': 2,
      'passwords': passwords.map((p) => p.toJson()).toList(),
      'folders': folders.map((f) => f.toJson()).toList(),
    }));

    return compute(_encrypt, (plaintext, password));
  }

  /// Returns the saved path, or null if the user cancelled.
  Future<String?> saveBackupFile(Uint8List bytes) {
    return FilePicker.platform.saveFile(
      dialogTitle: 'Save Backup',
      fileName: 'passwords_backup.pwvault',
      bytes: bytes,
    );
  }

  /// Returns the content of the picked file, or null if the user cancelled.
  Future<Uint8List?> pickBackupFile() async {
    // Any file type: Android has no MIME type for .pwvault to filter by.
    final result = await FilePicker.platform.pickFiles();
    final path = result?.files.single.path;
    if (path == null) return null;

    try {
      return await File(path).readAsBytes();
    } finally {
      // On mobile the picker copies the file into the app cache. Don't leave
      // a copy of an unencrypted backup behind.
      if (Platform.isAndroid || Platform.isIOS) {
        await FilePicker.platform.clearTemporaryFiles();
      }
    }
  }

  Future<Uint8List> decryptBackup(Uint8List bytes, String password) {
    return compute(_decrypt, (bytes, password));
  }

  /// Parses decrypted (or old unencrypted) backup JSON. Throws if any entry is
  /// invalid, so nothing is imported from a damaged file.
  static BackupData parseBackup(Uint8List jsonBytes) {
    final dynamic decoded = jsonDecode(utf8.decode(jsonBytes));

    final List<dynamic> passwordsJson;
    List<dynamic> foldersJson = const [];
    if (decoded is List<dynamic>) {
      // Legacy format (flat list of passwords)
      passwordsJson = decoded;
    } else if (decoded is Map<String, dynamic> &&
        decoded['passwords'] is List<dynamic>) {
      passwordsJson = decoded['passwords'];
      foldersJson = decoded['folders'] ?? const [];
    } else {
      throw const FormatException('Not a passwords backup');
    }

    return BackupData(
      passwords: passwordsJson.map((p) => Password.fromJson(p)..id = null).toList(),
      folders: foldersJson.map((f) => Folder.fromJson(f)..id = null).toList(),
    );
  }

  /// Returns the number of passwords added.
  Future<int> importBackup(BackupData data) {
    return DatabaseHelper.instance.importAll(data.passwords, data.folders);
  }

  Future<bool> requestPermission() async {
    var status = await Permission.storage.status;
    if (!status.isGranted) {
      status = await Permission.storage.request();
    }
    return status.isGranted;
  }
}

// Key derivation is deliberately slow, so both run in a background isolate.
Future<Uint8List> _encrypt((Uint8List, String) args) =>
    BackupCrypto.encrypt(args.$1, args.$2);

Future<Uint8List> _decrypt((Uint8List, String) args) =>
    BackupCrypto.decrypt(args.$1, args.$2);
