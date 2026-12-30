import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// The password is wrong, or the file was modified. Authenticated encryption
/// cannot tell the two apart.
class BackupDecryptionException implements Exception {
  const BackupDecryptionException();
}

/// Password-based encryption for backup files.
///
/// The key is derived with Argon2id and the data is sealed with AES-256-GCM.
///
/// Layout (integers are big-endian):
///   magic (8) | memory KiB (4) | iterations (4) | salt (16) | nonce (12)
///   | ciphertext | tag (16)
///
/// Everything before the ciphertext is authenticated as associated data.
class BackupCrypto {
  static const int defaultMemoryKiB = 64 * 1024;
  static const int defaultIterations = 3;

  static final Uint8List _magic = ascii.encode('PWVAULT1');
  static const int _saltOffset = 16;
  static const int _nonceOffset = 32;
  static const int _headerLength = 44;
  static const int _tagLength = 16;

  // Upper bounds, so a crafted file cannot exhaust the device's memory.
  static const int _maxMemoryKiB = 256 * 1024;
  static const int _maxIterations = 10;

  static final AesGcm _cipher = DartAesGcm.with256bits();

  static bool isEncrypted(Uint8List bytes) {
    if (bytes.length < _magic.length) return false;
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic[i]) return false;
    }
    return true;
  }

  static Future<Uint8List> encrypt(
    Uint8List plaintext,
    String password, {
    int memoryKiB = defaultMemoryKiB,
    int iterations = defaultIterations,
  }) async {
    final random = Random.secure();
    final header = Uint8List(_headerLength)..setAll(0, _magic);
    ByteData.sublistView(header)
      ..setUint32(8, memoryKiB)
      ..setUint32(12, iterations);
    for (var i = _saltOffset; i < _headerLength; i++) {
      header[i] = random.nextInt(256);
    }

    final box = await _cipher.encrypt(
      plaintext,
      secretKey: await _deriveKey(header, password),
      nonce: Uint8List.sublistView(header, _nonceOffset),
      aad: header,
    );

    return (BytesBuilder(copy: false)
          ..add(header)
          ..add(box.cipherText)
          ..add(box.mac.bytes))
        .takeBytes();
  }

  static Future<Uint8List> decrypt(Uint8List bytes, String password) async {
    if (!isEncrypted(bytes) || bytes.length < _headerLength + _tagLength) {
      throw const FormatException('Not a valid encrypted backup');
    }
    final header = Uint8List.sublistView(bytes, 0, _headerLength);
    final tagOffset = bytes.length - _tagLength;

    try {
      final plaintext = await _cipher.decrypt(
        SecretBox(
          Uint8List.sublistView(bytes, _headerLength, tagOffset),
          nonce: Uint8List.sublistView(header, _nonceOffset),
          mac: Mac(Uint8List.sublistView(bytes, tagOffset)),
        ),
        secretKey: await _deriveKey(header, password),
        aad: header,
      );
      return Uint8List.fromList(plaintext);
    } on SecretBoxAuthenticationError {
      throw const BackupDecryptionException();
    }
  }

  static Future<SecretKey> _deriveKey(Uint8List header, String password) {
    final data = ByteData.sublistView(header);
    final memoryKiB = data.getUint32(8);
    final iterations = data.getUint32(12);
    if (memoryKiB < 8 ||
        memoryKiB > _maxMemoryKiB ||
        iterations < 1 ||
        iterations > _maxIterations) {
      throw const FormatException('Unsupported backup parameters');
    }
    return DartArgon2id(
      parallelism: 1,
      memory: memoryKiB,
      iterations: iterations,
      hashLength: 32,
    ).deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: Uint8List.sublistView(header, _saltOffset, _nonceOffset),
    );
  }
}
