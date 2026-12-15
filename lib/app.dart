import 'dart:async';

import 'package:flutter/material.dart';

import 'data/profile_repository.dart';
import 'data/session_repository.dart';
import 'data/settings_repository.dart';
import 'services/floating_overlay_platform.dart';
import 'screens/duty_shell.dart';
import 'screens/profile_selection_screen.dart';
import 'state/floating_timer_controller.dart';
import 'state/profile_store.dart';
import 'state/timer_store.dart';
import 'theme/app_theme.dart';

class DutyApp extends StatefulWidget {
  const DutyApp({
    this.profileRepository,
    this.sessionRepository,
    this.settingsRepository,
    this.floatingOverlayPlatform,
    super.key,
  });

  final ProfileRepository? profileRepository;
  final SessionRepository? sessionRepository;
  final SettingsRepository? settingsRepository;
  final FloatingOverlayPlatform? floatingOverlayPlatform;

  @override
  State<DutyApp> createState() => _DutyAppState();
}

class _DutyAppState extends State<DutyApp> {
  late final ProfileStore _profileStore;
  late final TimerStore _timerStore;
  late final FloatingTimerController _floatingTimerController;
  late final SessionRepository _sessionRepository;
  late final Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _profileStore = ProfileStore(
      repository: widget.profileRepository ?? SqliteProfileRepository(),
    );
    _sessionRepository = widget.sessionRepository ?? SqliteSessionRepository();
    _timerStore = TimerStore(repository: _sessionRepository);
    _floatingTimerController = FloatingTimerController(
      timerStore: _timerStore,
      settingsRepository:
          widget.settingsRepository ?? SqliteSettingsRepository(),
      platform:
          widget.floatingOverlayPlatform ??
          MethodChannelFloatingOverlayPlatform(),
    );
    unawaited(_floatingTimerController.initialize());
    _initialization = _profileStore.initialize();
  }

  @override
  void dispose() {
    _profileStore.dispose();
    _timerStore.dispose();
    _floatingTimerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DUTY',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: FutureBuilder<void>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _StartupError(error: snapshot.error!);
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: DutyColors.orange),
              ),
            );
          }
          return AnimatedBuilder(
            animation: _profileStore,
            builder: (context, _) {
              final activeProfile = _profileStore.activeProfile;
              if (activeProfile == null) {
                return ProfileSelectionScreen(profileStore: _profileStore);
              }
              return DutyShell(
                profileStore: _profileStore,
                timerStore: _timerStore,
                floatingTimerController: _floatingTimerController,
                sessionRepository: _sessionRepository,
                profile: activeProfile,
              );
            },
          );
        },
      ),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Could not open DUTY local storage:\n$error'),
        ),
      ),
    );
  }
}
