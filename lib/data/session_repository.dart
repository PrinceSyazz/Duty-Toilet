import '../database/database_helper.dart';
import '../models/session.dart';

abstract interface class SessionRepository {
  Future<ActiveSession?> getActiveSession(int profileId);

  Future<ActiveSession> startActiveSession({
    required int profileId,
    required DateTime startTime,
  });

  Future<Session> completeActiveSession({
    required int profileId,
    required DateTime endTime,
  });

  Future<void> discardActiveSession(int profileId);

  Future<List<Session>> getSessions({
    required int profileId,
    DateTime? startInclusive,
    DateTime? endExclusive,
  });
}

class SqliteSessionRepository implements SessionRepository {
  SqliteSessionRepository({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  @override
  Future<ActiveSession?> getActiveSession(int profileId) {
    return _databaseHelper.getActiveSession(profileId);
  }

  @override
  Future<ActiveSession> startActiveSession({
    required int profileId,
    required DateTime startTime,
  }) {
    return _databaseHelper.startActiveSession(
      profileId: profileId,
      startTime: startTime,
    );
  }

  @override
  Future<Session> completeActiveSession({
    required int profileId,
    required DateTime endTime,
  }) {
    return _databaseHelper.completeActiveSession(
      profileId: profileId,
      endTime: endTime,
    );
  }

  @override
  Future<void> discardActiveSession(int profileId) {
    return _databaseHelper.discardActiveSession(profileId);
  }

  @override
  Future<List<Session>> getSessions({
    required int profileId,
    DateTime? startInclusive,
    DateTime? endExclusive,
  }) {
    return _databaseHelper.getSessions(
      profileId: profileId,
      startInclusive: startInclusive,
      endExclusive: endExclusive,
    );
  }
}
