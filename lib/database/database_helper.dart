import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/profile.dart';
import '../models/session.dart';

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

  Future<String?> getSetting(String key) async {
    final database = await this.database;
    final rows = await database.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single['value']! as String;
  }

  Future<void> setSetting(String key, String value) async {
    final database = await this.database;
    await database.insert('app_settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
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

  Future<ActiveSession?> getActiveSession(int profileId) async {
    final database = await this.database;
    final rows = await database.query(
      'active_sessions',
      where: 'user_id = ?',
      whereArgs: [profileId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.single;
    return ActiveSession(
      id: row['id']! as int,
      profileId: row['user_id']! as int,
      startTime: DateTime.parse(row['start_time']! as String).toUtc(),
    );
  }

  Future<ActiveSession> startActiveSession({
    required int profileId,
    required DateTime startTime,
  }) async {
    final database = await this.database;
    final id = await database.insert('active_sessions', {
      'user_id': profileId,
      'start_time': startTime.toUtc().toIso8601String(),
    });
    return ActiveSession(
      id: id,
      profileId: profileId,
      startTime: startTime.toUtc(),
    );
  }

  Future<void> discardActiveSession(int profileId) async {
    final database = await this.database;
    await database.delete(
      'active_sessions',
      where: 'user_id = ?',
      whereArgs: [profileId],
    );
  }

  Future<Session> completeActiveSession({
    required int profileId,
    required DateTime endTime,
  }) async {
    final database = await this.database;
    return database.transaction((transaction) async {
      final rows = await transaction.query(
        'active_sessions',
        where: 'user_id = ?',
        whereArgs: [profileId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('There is no active session for profile $profileId.');
      }

      final startTime = DateTime.parse(
        rows.single['start_time']! as String,
      ).toUtc();
      final completedAt = endTime.toUtc();
      final elapsedSeconds = completedAt.difference(startTime).inSeconds;
      final sessionId = await transaction.insert('sessions', {
        'user_id': profileId,
        'start_time': startTime.toIso8601String(),
        'end_time': completedAt.toIso8601String(),
        'duration_seconds': elapsedSeconds < 0 ? 0 : elapsedSeconds,
      });
      await transaction.delete(
        'active_sessions',
        where: 'user_id = ?',
        whereArgs: [profileId],
      );

      return Session(
        id: sessionId,
        profileId: profileId,
        startTime: startTime,
        endTime: completedAt,
        durationSeconds: elapsedSeconds < 0 ? 0 : elapsedSeconds,
      );
    });
  }

  Future<List<Session>> getSessions({
    required int profileId,
    DateTime? startInclusive,
    DateTime? endExclusive,
  }) async {
    final database = await this.database;
    final conditions = <String>['user_id = ?'];
    final arguments = <Object?>[profileId];
    if (startInclusive != null) {
      conditions.add('start_time >= ?');
      arguments.add(startInclusive.toUtc().toIso8601String());
    }
    if (endExclusive != null) {
      conditions.add('start_time < ?');
      arguments.add(endExclusive.toUtc().toIso8601String());
    }
    final rows = await database.query(
      'sessions',
      where: conditions.join(' AND '),
      whereArgs: arguments,
      orderBy: 'start_time DESC',
    );
    return rows.map(_sessionFromRow).toList(growable: false);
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

  Session _sessionFromRow(Map<String, Object?> row) {
    return Session(
      id: row['id']! as int,
      profileId: row['user_id']! as int,
      startTime: DateTime.parse(row['start_time']! as String).toUtc(),
      endTime: DateTime.parse(row['end_time']! as String).toUtc(),
      durationSeconds: row['duration_seconds']! as int,
    );
  }
}
