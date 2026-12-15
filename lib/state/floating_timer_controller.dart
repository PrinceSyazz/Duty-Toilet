import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/settings_repository.dart';
import '../services/floating_overlay_platform.dart';
import 'timer_store.dart';

class FloatingTimerController extends ChangeNotifier
    with WidgetsBindingObserver {
  FloatingTimerController({
    required TimerStore timerStore,
    required SettingsRepository settingsRepository,
    required FloatingOverlayPlatform platform,
  }) : _timerStore = timerStore,
       _settingsRepository = settingsRepository,
       _platform = platform {
    WidgetsBinding.instance.addObserver(this);
    _timerStore.addListener(_handleTimerChanged);
    _stopEvents = _platform.stoppedProfileIds.listen(
      (_) => unawaited(_timerStore.refreshActiveSession()),
      onError: (Object error) {
        _error = error;
        notifyListeners();
      },
    );
  }

  final TimerStore _timerStore;
  final SettingsRepository _settingsRepository;
  final FloatingOverlayPlatform _platform;
  StreamSubscription<int>? _stopEvents;
  bool _isEnabled = false;
  bool _hasPermission = false;
  bool _isLoading = true;
  bool _isUpdating = false;
  bool _isSyncing = false;
  bool _syncRequested = false;
  bool _pendingEnable = false;
  Object? _error;
  String? _runningSessionKey;

  bool get isSupported => _platform.isSupported;
  bool get isEnabled => _isEnabled;
  bool get hasPermission => _hasPermission;
  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  Object? get error => _error;

  Future<void> initialize() async {
    try {
      _isEnabled = await _settingsRepository.getFloatingTimerEnabled();
      if (_platform.isSupported) {
        _hasPermission = await _platform.hasPermission();
      }
      if (_isEnabled && !_hasPermission) {
        _error = 'Allow display over other apps to use the floating timer.';
      }
    } catch (error) {
      _error = error;
    } finally {
      _isLoading = false;
      notifyListeners();
      await _synchronizeTimer();
    }
  }

  Future<void> setEnabled(bool enabled) async {
    if (_isUpdating || enabled == _isEnabled) {
      return;
    }
    if (!_platform.isSupported) {
      _error = 'Floating timer overlays are available on Android only.';
      notifyListeners();
      return;
    }

    _isUpdating = true;
    _error = null;
    notifyListeners();
    try {
      if (enabled) {
        _hasPermission = await _platform.hasPermission();
        if (!_hasPermission) {
          _pendingEnable = true;
          await _platform.requestPermission();
          _error = 'Grant overlay access in Android Settings, then return.';
          return;
        }
      }
      _pendingEnable = false;
      _isEnabled = enabled;
      await _settingsRepository.setFloatingTimerEnabled(enabled);
      if (!enabled) {
        await _platform.stop();
        _runningSessionKey = null;
      }
      await _synchronizeTimer();
    } catch (error) {
      _error = error;
      rethrow;
    } finally {
      _isUpdating = false;
      notifyListeners();
    }
  }

  Future<void> requestPermission() async {
    if (!_platform.isSupported) {
      _error = 'Floating timer overlays are available on Android only.';
      notifyListeners();
      return;
    }
    _error = null;
    notifyListeners();
    try {
      await _platform.requestPermission();
      _error = 'Grant overlay access in Android Settings, then return.';
    } catch (error) {
      _error = error;
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _platform.isSupported) {
      unawaited(_refreshPermission());
    }
  }

  Future<void> _refreshPermission() async {
    try {
      _hasPermission = await _platform.hasPermission();
      if (_pendingEnable && _hasPermission) {
        _pendingEnable = false;
        _isEnabled = true;
        _error = null;
        await _settingsRepository.setFloatingTimerEnabled(true);
      } else if (_pendingEnable && !_hasPermission) {
        _error =
            'Overlay access was not granted. The normal timer still works.';
      }
      notifyListeners();
      await _synchronizeTimer();
    } catch (error) {
      _error = error;
      notifyListeners();
    }
  }

  void _handleTimerChanged() {
    unawaited(_synchronizeTimer());
  }

  Future<void> _synchronizeTimer() async {
    if (_isSyncing) {
      _syncRequested = true;
      return;
    }
    _isSyncing = true;
    try {
      do {
        _syncRequested = false;
        if (!_platform.isSupported) {
          return;
        }
        final activeSession = _timerStore.activeSession;
        if (!_isEnabled ||
            !_hasPermission ||
            activeSession == null ||
            _timerStore.isAwaitingRecoveryDecision) {
          if (_runningSessionKey != null) {
            await _platform.stop();
            _runningSessionKey = null;
          }
          continue;
        }

        final sessionKey =
            '${activeSession.profileId}:${activeSession.startTime.toUtc().millisecondsSinceEpoch}';
        if (_runningSessionKey == sessionKey) {
          continue;
        }
        await _platform.start(
          profileId: activeSession.profileId,
          startTimeMillis: activeSession.startTime
              .toUtc()
              .millisecondsSinceEpoch,
        );
        _runningSessionKey = sessionKey;
        _error = null;
        notifyListeners();
      } while (_syncRequested);
    } catch (error) {
      _error = error;
      _runningSessionKey = null;
      notifyListeners();
    } finally {
      _isSyncing = false;
      if (_syncRequested) {
        unawaited(_synchronizeTimer());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timerStore.removeListener(_handleTimerChanged);
    unawaited(_stopEvents?.cancel());
    super.dispose();
  }
}
