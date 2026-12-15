import 'dart:io';

import 'package:duty/database/database_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory databaseDirectory;
  late DatabaseHelper databaseHelper;

  setUp(() async {
    sqfliteFfiInit();
    databaseDirectory = await Directory.systemTemp.createTemp('duty-test-');
    databaseHelper = DatabaseHelper(
      factory: databaseFactoryFfi,
      databasePathProvider: () async => databaseDirectory.path,
    );
  });

  tearDown(() async {
    await databaseHelper.close();
    await databaseDirectory.delete(recursive: true);
  });

  test('profiles persist across database reopen', () async {
    final profile = await databaseHelper.createProfile(
      name: '  Alex  ',
      avatar: '🐻',
    );
    await databaseHelper.setActiveProfileId(profile.id);
    await databaseHelper.close();

    databaseHelper = DatabaseHelper(
      factory: databaseFactoryFfi,
      databasePathProvider: () async => databaseDirectory.path,
    );
    final profiles = await databaseHelper.getProfiles();

    expect(profiles, hasLength(1));
    expect(profiles.single.name, 'Alex');
    expect(profiles.single.avatar, '🐻');
    expect(await databaseHelper.getActiveProfileId(), profile.id);
  });

  test(
    'deleting a profile cascades through sessions and active timers',
    () async {
      final profile = await databaseHelper.createProfile(
        name: 'Alex',
        avatar: '🐻',
      );
      final database = await databaseHelper.database;
      await database.insert('sessions', {
        'user_id': profile.id,
        'start_time': DateTime.utc(2026).toIso8601String(),
        'end_time': DateTime.utc(
          2026,
        ).add(const Duration(minutes: 2)).toIso8601String(),
        'duration_seconds': 120,
      });
      await database.insert('active_sessions', {
        'user_id': profile.id,
        'start_time': DateTime.utc(2026).toIso8601String(),
      });
      await databaseHelper.setActiveProfileId(profile.id);

      await databaseHelper.deleteProfile(profile.id);

      expect(await databaseHelper.getProfiles(), isEmpty);
      expect(await database.query('sessions'), isEmpty);
      expect(await database.query('active_sessions'), isEmpty);
      expect(await databaseHelper.getActiveProfileId(), isNull);
    },
  );

  test('profiles have isolated sessions and one active timer each', () async {
    final firstProfile = await databaseHelper.createProfile(
      name: 'Alex',
      avatar: '🐻',
    );
    final secondProfile = await databaseHelper.createProfile(
      name: 'Sam',
      avatar: '🐸',
    );
    final database = await databaseHelper.database;
    await database.insert('sessions', {
      'user_id': firstProfile.id,
      'start_time': DateTime.utc(2026).toIso8601String(),
      'end_time': DateTime.utc(
        2026,
      ).add(const Duration(minutes: 2)).toIso8601String(),
      'duration_seconds': 120,
    });
    await database.insert('active_sessions', {
      'user_id': firstProfile.id,
      'start_time': DateTime.utc(2026).toIso8601String(),
    });
    await database.insert('active_sessions', {
      'user_id': secondProfile.id,
      'start_time': DateTime.utc(
        2026,
      ).add(const Duration(hours: 1)).toIso8601String(),
    });

    expect(
      await database.query(
        'sessions',
        where: 'user_id = ?',
        whereArgs: [firstProfile.id],
      ),
      hasLength(1),
    );
    expect(
      await database.query(
        'sessions',
        where: 'user_id = ?',
        whereArgs: [secondProfile.id],
      ),
      isEmpty,
    );
    expect(await database.query('active_sessions'), hasLength(2));
    await expectLater(
      database.insert('active_sessions', {
        'user_id': firstProfile.id,
        'start_time': DateTime.utc(2026).toIso8601String(),
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test(
    'an active timer survives reopening and stop saves its duration',
    () async {
      final profile = await databaseHelper.createProfile(
        name: 'Alex',
        avatar: '🐻',
      );
      final startTime = DateTime.utc(2026, 12, 15, 5);
      final endTime = startTime.add(const Duration(minutes: 4, seconds: 12));
      await databaseHelper.startActiveSession(
        profileId: profile.id,
        startTime: startTime,
      );
      await databaseHelper.close();
      databaseHelper = DatabaseHelper(
        factory: databaseFactoryFfi,
        databasePathProvider: () async => databaseDirectory.path,
      );

      final unfinished = await databaseHelper.getActiveSession(profile.id);
      expect(unfinished?.startTime, startTime);

      final completed = await databaseHelper.completeActiveSession(
        profileId: profile.id,
        endTime: endTime,
      );
      expect(completed.durationSeconds, 252);
      expect(await databaseHelper.getActiveSession(profile.id), isNull);
      expect(
        (await databaseHelper.getSessions(profileId: profile.id)).single.id,
        completed.id,
      );
    },
  );
}
