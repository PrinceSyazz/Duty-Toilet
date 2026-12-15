import 'package:duty/data/session_repository.dart';
import 'package:duty/models/session.dart';
import 'package:duty/state/timer_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('elapsed time is recalculated from the saved start timestamp', () async {
    var now = DateTime.utc(2026, 12, 15, 5);
    final repository = _MemorySessionRepository();
    final timerStore = TimerStore(repository: repository, clock: () => now);
    addTearDown(timerStore.dispose);

    await timerStore.loadForProfile(7);
    await timerStore.start();
    now = now.add(const Duration(minutes: 5, seconds: 4));

    expect(timerStore.elapsed, const Duration(minutes: 5, seconds: 4));

    final completed = await timerStore.stop();
    expect(completed?.duration, const Duration(minutes: 5, seconds: 4));
    expect(repository.activeSessions, isEmpty);
    expect(repository.completedSessions, hasLength(1));
  });

  test(
    'restored sessions ask for a decision and retain their original time',
    () async {
      var now = DateTime.utc(2026, 12, 15, 5);
      final repository = _MemorySessionRepository();
      repository.activeSessions[7] = ActiveSession(
        id: 1,
        profileId: 7,
        startTime: now.subtract(const Duration(minutes: 3)),
      );
      final timerStore = TimerStore(repository: repository, clock: () => now);
      addTearDown(timerStore.dispose);

      await timerStore.loadForProfile(7);
      expect(timerStore.isAwaitingRecoveryDecision, isTrue);
      expect(timerStore.elapsed, const Duration(minutes: 3));

      now = now.add(const Duration(minutes: 2));
      await timerStore.resumeRecoveredSession();
      expect(timerStore.isAwaitingRecoveryDecision, isFalse);
      expect(timerStore.elapsed, const Duration(minutes: 5));

      final completed = await timerStore.stop();
      expect(completed?.duration, const Duration(minutes: 5));
    },
  );

  test('discarded interrupted sessions are not completed history', () async {
    final now = DateTime.utc(2026, 12, 15, 5);
    final repository = _MemorySessionRepository()
      ..activeSessions[7] = ActiveSession(
        id: 1,
        profileId: 7,
        startTime: now.subtract(const Duration(minutes: 3)),
      );
    final timerStore = TimerStore(repository: repository, clock: () => now);
    addTearDown(timerStore.dispose);

    await timerStore.loadForProfile(7);
    await timerStore.discardRecoveredSession();

    expect(timerStore.activeSession, isNull);
    expect(repository.activeSessions, isEmpty);
    expect(repository.completedSessions, isEmpty);
  });
}

class _MemorySessionRepository implements SessionRepository {
  final Map<int, ActiveSession> activeSessions = {};
  final List<Session> completedSessions = [];
  int _nextId = 2;

  @override
  Future<ActiveSession?> getActiveSession(int profileId) async =>
      activeSessions[profileId];

  @override
  Future<ActiveSession> startActiveSession({
    required int profileId,
    required DateTime startTime,
  }) async {
    if (activeSessions.containsKey(profileId)) {
      throw StateError('A session is already active.');
    }
    final session = ActiveSession(
      id: _nextId++,
      profileId: profileId,
      startTime: startTime.toUtc(),
    );
    activeSessions[profileId] = session;
    return session;
  }

  @override
  Future<Session> completeActiveSession({
    required int profileId,
    required DateTime endTime,
  }) async {
    final active = activeSessions.remove(profileId);
    if (active == null) {
      throw StateError('No session is active.');
    }
    final completed = Session(
      id: _nextId++,
      profileId: profileId,
      startTime: active.startTime,
      endTime: endTime,
      durationSeconds: active.elapsedAt(endTime).inSeconds,
    );
    completedSessions.add(completed);
    return completed;
  }

  @override
  Future<void> discardActiveSession(int profileId) async {
    activeSessions.remove(profileId);
  }

  @override
  Future<List<Session>> getSessions({
    required int profileId,
    DateTime? startInclusive,
    DateTime? endExclusive,
  }) async => completedSessions;
}
