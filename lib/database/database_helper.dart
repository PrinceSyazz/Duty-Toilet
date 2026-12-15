import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/profile.dart';

class DatabaseHelper {
  DatabaseHelper({
    DatabaseFactory? factory,
    Future<String> Function()? databasePathProvider,
  }) : _factory = factory ?? databaseFactory,
       _databasePathProvider = databasePathProvider ?? getDatabasesPath;

  static final DatabaseHelper instance = DatabaseHelper();
  static const databaseName = 'duty.db';
  static const databaseVersion = 1;

  final DatabaseFactory _factory;
  final Future<String> Function() _databasePathProvider;
  Database? _database;

  Future<Database> get database async {
    if (_database case final database?) {
      return database;
    }

    final path = join(await _databasePathProvider(), databaseName);
    final database = await _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createSchema,
      ),
    );
    _database = database;
    return database;
  }

  Future<void> _createSchema(Database database, int version) async {
    await database.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        avatar TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE TABLE active_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL UNIQUE,
        start_time TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<List<Profile>> getProfiles() async {
    final database = await this.database;
    final rows = await database.query('users', orderBy: 'created_at, id');
    return rows.map(_profileFromRow).toList(growable: false);
  }

  Future<Profile> createProfile({
    required String name,
    required String avatar,
  }) async {
    final database = await this.database;
    final createdAt = DateTime.now().toUtc();
    final id = await database.insert('users', {
      'name': name.trim(),
      'avatar': avatar,
      'created_at': createdAt.toIso8601String(),
    });

    return Profile(
      id: id,
      name: name.trim(),
      avatar: avatar,
      createdAt: createdAt,
    );
  }

  Future<int?> getActiveProfileId() async {
    final database = await this.database;
    final rows = await database.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['active_profile_id'],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return int.tryParse(rows.single['value']! as String);
  }

  Future<void> setActiveProfileId(int? id) async {
    final database = await this.database;
    if (id == null) {
      await database.delete(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['active_profile_id'],
      );
      return;
    }
    await database.insert('app_settings', {
      'key': 'active_profile_id',
      'value': id.toString(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteProfile(int id) async {
    final database = await this.database;
    await database.transaction((transaction) async {
      await transaction.delete('users', where: 'id = ?', whereArgs: [id]);
      final activeRows = await transaction.query(
        'app_settings',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: ['active_profile_id'],
        limit: 1,
      );
      if (activeRows.isNotEmpty &&
          activeRows.single['value'] == id.toString()) {
        await transaction.delete(
          'app_settings',
          where: 'key = ?',
          whereArgs: ['active_profile_id'],
        );
      }
    });
  }

  Future<void> close() async {
    final database = _database;
    if (database != null) {
      await database.close();
      _database = null;
    }
  }

  Profile _profileFromRow(Map<String, Object?> row) {
    return Profile(
      id: row['id']! as int,
      name: row['name']! as String,
      avatar: row['avatar']! as String,
      createdAt: DateTime.parse(row['created_at']! as String).toLocal(),
    );
  }
}
