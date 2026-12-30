import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passwords/data/services/backup_crypto.dart';
import 'package:passwords/data/services/backup_service.dart';

final _plain = utf8.encode('{"passwords":[{"title":"Bank","password":"s3cret-ü"}]}');

// Light key derivation keeps the tests fast; decrypt reads it from the header.
Future<Uint8List> _seal() =>
    BackupCrypto.encrypt(_plain, 'correct horse', memoryKiB: 64, iterations: 1);

Future<Uint8List> _open(Uint8List bytes) => BackupCrypto.decrypt(bytes, 'correct horse');

void main() {
  test('round trip with the real parameters', () async {
    final sealed = await BackupCrypto.encrypt(_plain, 'correct horse');
    expect(BackupCrypto.isEncrypted(sealed), isTrue);
    expect(latin1.decode(sealed), isNot(contains('Bank')));
    expect(await _open(sealed), _plain);
  });

  test('same data and password never give the same file', () async {
    expect((await _seal()).sublist(16), isNot((await _seal()).sublist(16)));
  });

  test('wrong password is rejected, also across an isolate', () async {
    final sealed = await _seal();
    expect(
      compute((Uint8List b) => BackupCrypto.decrypt(b, 'wrong'), sealed),
      throwsA(isA<BackupDecryptionException>()),
    );
  });

  test('a change in salt, nonce, data or tag is detected', () async {
    final sealed = await _seal();
    for (final i in [16, 32, 44, sealed.length - 1]) {
      final tampered = Uint8List.fromList(sealed)..[i] ^= 1;
      await expectLater(_open(tampered), throwsA(isA<BackupDecryptionException>()));
    }
  });

  test('truncated files and extreme parameters are rejected', () async {
    final sealed = await _seal();
    expect(() => _open(sealed.sublist(0, 50)), throwsFormatException);
    final greedy = Uint8List.fromList(sealed)..[8] = 0xff;
    expect(() => _open(greedy), throwsFormatException);
  });

  test('old plain JSON backups are still read', () {
    final v2 = utf8.encode(jsonEncode({
      'version': 2,
      'passwords': [
        {'id': 7, 'title': 'A', 'username': 'u', 'password': 'p', 'folder': 'Work', 'created_at': 'x'},
      ],
      'folders': [
        {'id': 3, 'name': 'Work', 'created_at': 'x'},
      ],
    }));
    expect(BackupCrypto.isEncrypted(v2), isFalse);
    final data = BackupService.parseBackup(v2);
    expect(data.passwords.single.folder, 'Work');
    expect(data.passwords.single.id, isNull);
    expect(data.folders.single.name, 'Work');

    final v1 = utf8.encode('[{"id":1,"title":"A","username":"u","password":"p","created_at":"x"}]');
    expect(BackupService.parseBackup(v1).passwords.single.folder, 'General');
  });

  test('unrelated JSON is rejected', () {
    expect(() => BackupService.parseBackup(utf8.encode('{"a":1}')), throwsFormatException);
  });
}
