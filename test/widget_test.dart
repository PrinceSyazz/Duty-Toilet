import 'package:duty/app.dart';
import 'package:duty/data/profile_repository.dart';
import 'package:duty/data/session_repository.dart';
import 'package:duty/data/settings_repository.dart';
import 'package:duty/models/profile.dart';
import 'package:duty/models/session.dart';
import 'package:duty/services/floating_overlay_platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('creates a profile and opens the Home screen', (tester) async {
    await tester.pumpWidget(
      _createApp(
        profileRepository: _MemoryProfileRepository(),
        sessionRepository: _MemorySessionRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('A little time for you.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile-name-field')), 'Alex');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Your time, your throne.'), findsOneWidget);
    expect(find.text('Alex'), findsOneWidget);
  });

  testWidgets('bottom navigation and home swipe stay in sync', (tester) async {
    await tester.pumpWidget(
      _createApp(
        profileRepository: _MemoryProfileRepository(),
        sessionRepository: _MemorySessionRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('profile-name-field')), 'Alex');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-history')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing here yet!'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-home')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('home-swipe-surface')),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fun Facts'), findsWidgets);
    await tester.drag(
      find.byKey(const Key('fun-fact-page-view')),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Fact 2 · swipe for another'), findsOneWidget);
  });

  testWidgets('home and settings render at compact and wide sizes', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [const Size(320, 640), const Size(1200, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      final profiles = _MemoryProfileRepository();
      final profile = await profiles.createProfile(name: 'Alex', avatar: '🐻');
      await profiles.setActiveProfileId(profile.id);
      await tester.pumpWidget(
        _createApp(
          profileRepository: profiles,
          sessionRepository: _MemorySessionRepository(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('nav-history')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('nav-facts')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('floating-timer-switch')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('existing profiles can be switched and deleted', (tester) async {
    final repository = _MemoryProfileRepository();
    final sessionRepository = _MemorySessionRepository();
    await repository.createProfile(name: 'Sam', avatar: '🐻');
    await repository.setActiveProfileId(1);
    await tester.pumpWidget(
      _createApp(
        profileRepository: repository,
        sessionRepository: sessionRepository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete this profile'));
    await tester.pumpAndSettle();
    expect(find.textContaining('all sessions saved'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsWidgets);

    await tester.tap(find.text('Delete this profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete profile'));
    await tester.pumpAndSettle();

    expect(find.text('A little time for you.'), findsOneWidget);
  });

  testWidgets('timer start and stop save a completed session', (tester) async {
    final profiles = _MemoryProfileRepository();
    final sessionRepository = _MemorySessionRepository();
    final profile = await profiles.createProfile(name: 'Alex', avatar: '🐻');
    await profiles.setActiveProfileId(profile.id);
    await tester.pumpWidget(
      _createApp(
        profileRepository: profiles,
        sessionRepository: sessionRepository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('start-timer')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('stop-timer')), findsOneWidget);
    expect(sessionRepository.activeSessions, hasLength(1));

    await tester.tap(find.byKey(const Key('stop-timer')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start-timer')), findsOneWidget);
    expect(sessionRepository.completedSessions, hasLength(1));
    expect(sessionRepository.activeSessions, isEmpty);
    expect(find.text('1 session'), findsOneWidget);
  });

  testWidgets('interrupted sessions require an explicit recovery choice', (
    tester,
  ) async {
    final profiles = _MemoryProfileRepository();
    final sessionRepository = _MemorySessionRepository();
    final profile = await profiles.createProfile(name: 'Alex', avatar: '🐻');
    await profiles.setActiveProfileId(profile.id);
    sessionRepository.activeSessions[profile.id] = ActiveSession(
      id: 1,
      profileId: profile.id,
      startTime: DateTime.now().toUtc().subtract(const Duration(minutes: 2)),
    );
    await tester.pumpWidget(
      _createApp(
        profileRepository: profiles,
        sessionRepository: sessionRepository,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('An unfinished session was found.'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('Discard'), findsOneWidget);
    expect(sessionRepository.activeSessions, hasLength(1));
    expect(sessionRepository.completedSessions, isEmpty);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(sessionRepository.activeSessions, isEmpty);
    expect(sessionRepository.completedSessions, isEmpty);
  });

  testWidgets('history filters periods and calculates real statistics', (
    tester,
  ) async {
    final profiles = _MemoryProfileRepository();
    final sessionRepository = _MemorySessionRepository();
    final profile = await profiles.createProfile(name: 'Alex', avatar: '🐻');
    await profiles.setActiveProfileId(profile.id);
    final today = DateTime.now();
    final morning = DateTime(today.year, today.month, today.day, 9);
    sessionRepository.completedSessions.addAll([
      Session(
        id: 1,
        profileId: profile.id,
        startTime: morning,
        endTime: morning.add(const Duration(minutes: 3)),
        durationSeconds: 180,
      ),
      Session(
        id: 2,
        profileId: profile.id,
        startTime: morning.add(const Duration(hours: 1)),
        endTime: morning.add(const Duration(hours: 1, minutes: 5)),
        durationSeconds: 300,
      ),
    ]);
    await tester.pumpWidget(
      _createApp(
        profileRepository: profiles,
        sessionRepository: sessionRepository,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-history')));
    await tester.pumpAndSettle();

    expect(find.text('2'), findsOneWidget);
    expect(find.text('8m 00s'), findsOneWidget);
    expect(find.text('4m 00s'), findsOneWidget);
    expect(find.textContaining('5m 00s / 3m 00s'), findsOneWidget);

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('history-next')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing here yet!'), findsOneWidget);
    await tester.tap(find.byKey(const Key('history-previous')));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('history-start-date')), findsOneWidget);
    expect(find.byKey(const Key('history-end-date')), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });
}

DutyApp _createApp({
  required ProfileRepository profileRepository,
  required SessionRepository sessionRepository,
}) {
  return DutyApp(
    profileRepository: profileRepository,
    sessionRepository: sessionRepository,
    settingsRepository: _MemorySettingsRepository(),
    floatingOverlayPlatform: _FakeFloatingOverlayPlatform(),
  );
}

class _MemorySettingsRepository implements SettingsRepository {
  bool floatingTimerEnabled = false;

  @override
  Future<bool> getFloatingTimerEnabled() async => floatingTimerEnabled;

  @override
  Future<void> setFloatingTimerEnabled(bool value) async {
    floatingTimerEnabled = value;
  }
}

class _FakeFloatingOverlayPlatform implements FloatingOverlayPlatform {
  @override
  bool get isSupported => false;

  @override
  Stream<int> get stoppedProfileIds => const Stream<int>.empty();

  @override
  Future<bool> hasPermission() async => false;

  @override
  Future<void> requestPermission() async {}

  @override
  Future<void> start({
    required int profileId,
    required int startTimeMillis,
  }) async {}

  @override
  Future<void> stop() async {}
}

class _MemorySessionRepository implements SessionRepository {
  final Map<int, ActiveSession> activeSessions = {};
  final List<Session> completedSessions = [];
  int _nextId = 1;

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
      throw StateError('No active session.');
    }
    final duration = active.elapsedAt(endTime).inSeconds;
    final session = Session(
      id: _nextId++,
      profileId: profileId,
      startTime: active.startTime,
      endTime: endTime,
      durationSeconds: duration,
    );
    completedSessions.add(session);
    return session;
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
  }) async {
    return completedSessions
        .where((session) => session.profileId == profileId)
        .where(
          (session) =>
              startInclusive == null ||
              !session.startTime.isBefore(startInclusive),
        )
        .where(
          (session) =>
              endExclusive == null || session.startTime.isBefore(endExclusive),
        )
        .toList();
  }
}

class _MemoryProfileRepository implements ProfileRepository {
  final List<Profile> _profiles = [];
  int? _activeId;
  int _nextId = 1;

  @override
  Future<List<Profile>> getProfiles() async => List.of(_profiles);

  @override
  Future<int?> getActiveProfileId() async => _activeId;

  @override
  Future<Profile> createProfile({
    required String name,
    required String avatar,
  }) async {
    final profile = Profile(
      id: _nextId++,
      name: name,
      avatar: avatar,
      createdAt: DateTime.now(),
    );
    _profiles.add(profile);
    return profile;
  }

  @override
  Future<void> setActiveProfileId(int? id) async {
    _activeId = id;
  }

  @override
  Future<void> deleteProfile(int id) async {
    _profiles.removeWhere((profile) => profile.id == id);
    if (_activeId == id) {
      _activeId = null;
    }
  }
}
