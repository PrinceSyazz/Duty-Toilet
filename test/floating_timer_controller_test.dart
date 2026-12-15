import 'dart:async';

import 'package:duty/data/session_repository.dart';
import 'package:duty/data/settings_repository.dart';
import 'package:duty/models/session.dart';
import 'package:duty/services/floating_overlay_platform.dart';
import 'package:duty/state/floating_timer_controller.dart';
import 'package:duty/state/timer_store.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'requests permission and starts and stops the overlay with the timer',
    () async {
      final repository = _MemorySessionRepository();
      final settings = _MemorySettingsRepository();
      final platform = _FakeFloatingOverlayPlatform();
      final timerStore = TimerStore(repository: repository);
      final controller = FloatingTimerController(
        timerStore: timerStore,
        settingsRepository: settings,
        platform: platform,
      );
      addTearDown(controller.dispose);
      addTearDown(timerStore.dispose);
      addTearDown(platform.dispose);

      await timerStore.loadForProfile(7);
      await controller.initialize();
      await controller.setEnabled(true);

      expect(platform.permissionRequests, 1);
      expect(controller.isEnabled, isFalse);

      platform.permissionGranted = true;
      controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(controller.isEnabled, isTrue);
      expect(settings.enabled, isTrue);
      await timerStore.start();
      await Future<void>.delayed(Duration.zero);

      expect(platform.startedProfileIds, [7]);

      await timerStore.stop();
      await Future<void>.delayed(Duration.zero);

      expect(platform.stopCalls, 1);
      expect(timerStore.activeSession, isNull);
    },
  );

  test(
    'refreshes timer state when the native overlay stops a session',
    () async {
      final repository = _MemorySessionRepository();
      final settings = _MemorySettingsRepository();
      final platform = _FakeFloatingOverlayPlatform()..permissionGranted = true;
      final timerStore = TimerStore(repository: repository);
      final controller = FloatingTimerController(
        timerStore: timerStore,
        settingsRepository: settings,
        platform: platform,
      );
      addTearDown(controller.dispose);
      addTearDown(timerStore.dispose);
      addTearDown(platform.dispose);

      await timerStore.loadForProfile(9);
      await controller.initialize();
      await controller.setEnabled(true);
      await timerStore.start();
      await Future<void>.delayed(Duration.zero);

      repository.activeSessions.remove(9);
      platform.stoppedEvents.add(9);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(timerStore.activeSession, isNull);
      expect(timerStore.completionRevision, 1);
      expect(platform.stopCalls, 1);
    },
  );
}

class _MemorySettingsRepository implements SettingsRepository {
  bool enabled = false;

  @override
  Future<bool> getFloatingTimerEnabled() async => enabled;

  @override
  Future<void> setFloatingTimerEnabled(bool value) async {
    enabled = value;
  }
}

class _FakeFloatingOverlayPlatform implements FloatingOverlayPlatform {
  final StreamController<int> _stoppedEvents =
      StreamController<int>.broadcast();
  final List<int> startedProfileIds = [];
  bool permissionGranted = false;
  int permissionRequests = 0;
  int stopCalls = 0;

  StreamController<int> get stoppedEvents => _stoppedEvents;

  @override
  bool get isSupported => true;

  @override
  Stream<int> get stoppedProfileIds => _stoppedEvents.stream;

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<void> requestPermission() async {
    permissionRequests++;
  }

  @override
  Future<void> start({
    required int profileId,
    required int startTimeMillis,
  }) async {
    startedProfileIds.add(profileId);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  Future<void> dispose() => _stoppedEvents.close();
}

class _MemorySessionRepository implements SessionRepository {
  final Map<int, ActiveSession> activeSessions = {};
  int _nextId = 1;

  @override
  Future<ActiveSession?> getActiveSession(int profileId) async =>
      activeSessions[profileId];

  @override
  Future<ActiveSession> startActiveSession({
    required int profileId,
    required DateTime startTime,
  }) async {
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
    final active = activeSessions.remove(profileId)!;
    final session = Session(
      id: _nextId++,
      profileId: profileId,
      startTime: active.startTime,
      endTime: endTime,
      durationSeconds: active.elapsedAt(endTime).inSeconds,
    );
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
  }) async => [];
}
