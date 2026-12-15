import '../database/database_helper.dart';
import '../models/profile.dart';

abstract interface class ProfileRepository {
  Future<List<Profile>> getProfiles();

  Future<int?> getActiveProfileId();

  Future<Profile> createProfile({required String name, required String avatar});

  Future<void> setActiveProfileId(int? id);

  Future<void> deleteProfile(int id);
}

class SqliteProfileRepository implements ProfileRepository {
  SqliteProfileRepository({DatabaseHelper? databaseHelper})
    : databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper databaseHelper;

  @override
  Future<List<Profile>> getProfiles() => databaseHelper.getProfiles();

  @override
  Future<int?> getActiveProfileId() => databaseHelper.getActiveProfileId();

  @override
  Future<Profile> createProfile({
    required String name,
    required String avatar,
  }) {
    return databaseHelper.createProfile(name: name, avatar: avatar);
  }

  @override
  Future<void> setActiveProfileId(int? id) =>
      databaseHelper.setActiveProfileId(id);

  @override
  Future<void> deleteProfile(int id) => databaseHelper.deleteProfile(id);
}
