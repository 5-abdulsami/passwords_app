import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/password_model.dart';
import '../models/folder_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('passwords.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';

    await db.execute('''
CREATE TABLE folders (
  id $idType,
  name TEXT NOT NULL UNIQUE,
  created_at $textType
)
''');

    await db.execute('''
CREATE TABLE passwords ( 
  id $idType, 
  title $textType,
  username $textType,
  password $textType,
  folder TEXT DEFAULT 'General',
  created_at $textType
  )
''');

    await _seedDefaultFolders(db);
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute("ALTER TABLE passwords ADD COLUMN folder TEXT DEFAULT 'General'");
      
      const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
      const textType = 'TEXT NOT NULL';

      await db.execute('''
CREATE TABLE IF NOT EXISTS folders (
  id $idType,
  name TEXT NOT NULL UNIQUE,
  created_at $textType
)
''');

      await _seedDefaultFolders(db);
    }
  }

  Future<void> _seedDefaultFolders(Database db) async {
    final now = DateTime.now().toIso8601String();
    await db.insert(
      'folders',
      {'name': 'General', 'created_at': now},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  // --- Password CRUD Operations ---

  Future<int> create(Password password) async {
    final db = await instance.database;
    return await db.insert('passwords', password.toMap());
  }

  Future<Password> readPassword(int id) async {
    final db = await instance.database;

    final maps = await db.query(
      'passwords',
      columns: ['id', 'title', 'username', 'password', 'folder', 'created_at'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Password.fromMap(maps.first);
    } else {
      throw Exception('ID $id not found');
    }
  }

  Future<List<Password>> readAllPasswords() async {
    final db = await instance.database;
    final result = await db.query('passwords', orderBy: 'created_at DESC');
    return result.map((json) => Password.fromMap(json)).toList();
  }

  Future<int> update(Password password) async {
    final db = await instance.database;

    return db.update(
      'passwords',
      password.toMap(),
      where: 'id = ?',
      whereArgs: [password.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await instance.database;

    return await db.delete(
      'passwords',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Folder CRUD Operations ---

  Future<int> createFolder(Folder folder) async {
    final db = await instance.database;
    return await db.insert(
      'folders',
      folder.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<Folder>> readAllFolders() async {
    final db = await instance.database;
    final result = await db.query('folders', orderBy: 'id ASC');
    return result.map((json) => Folder.fromMap(json)).toList();
  }

  Future<int> deleteFolder(int id, String folderName) async {
    final db = await instance.database;

    // First reassign all passwords in this folder to 'General'
    await db.update(
      'passwords',
      {'folder': 'General'},
      where: 'folder = ?',
      whereArgs: [folderName],
    );

    return await db.delete(
      'folders',
      where: 'id = ? AND name != ?',
      whereArgs: [id, 'General'], // Protect General folder from deletion
    );
  }

  // --- Restore ---

  /// Adds the given entries in one transaction, so a failure changes nothing.
  /// Passwords identical to an existing one are skipped.
  /// Returns the number of passwords added.
  Future<int> importAll(List<Password> passwords, List<Folder> folders) async {
    final db = await instance.database;

    return db.transaction((txn) async {
      for (final folder in folders) {
        await txn.insert(
          'folders',
          folder.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      (String, String, String, String) key(Password p) =>
          (p.title, p.username, p.password, p.folder);

      final existing = await txn.query('passwords');
      final seen = existing.map((row) => key(Password.fromMap(row))).toSet();
      var added = 0;
      for (final password in passwords) {
        if (!seen.add(key(password))) continue;
        await txn.insert('passwords', password.toMap());
        added++;
      }
      return added;
    });
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
