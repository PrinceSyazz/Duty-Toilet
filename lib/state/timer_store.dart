import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/session_repository.dart';
import '../models/session.dart';

class TimerStore extends ChangeNotifier with WidgetsBindingObserver {
  TimerStore({
    required SessionRepository repository,
    DateTime Function()? clock,
  }) : _repository = repository,
       _clock = clock ?? DateTime.now {
    WidgetsBinding.instance.addObserver(this);
  }

  final SessionRepository _repository;
  final DateTime Function() _clock;
  Timer? _ticker;
  ActiveSession? _activeSession;
  int? _profileId;
  int _loadGeneration = 0;
  bool _isLoading = false;
  bool _isAwaitingRecoveryDecision = false;
  bool _isProcessing = false;
  int _completionRevision = 0;
  Object? _error;

  ActiveSession? get activeSession => _activeSession;
  bool get isLoading => _isLoading;
  bool get isAwaitingRecoveryDecision => _isAwaitingRecoveryDecision;
  bool get isProcessing => _isProcessing;
  Object? get error => _error;
  int? get profileId => _profileId;
  int get completionRevision => _completionRevision;

  Duration get elapsed {
    final activeSession = _activeSession;
    if (activeSession == null) {
      return Duration.zero;
    }
    return activeSession.elapsedAt(_clock());
  }

  Future<void> loadForProfile(int profileId) async {
    final generation = ++_loadGeneration;
    _ticker?.cancel();
    _ticker = null;
    _profileId = profileId;
    _activeSession = null;
    _isAwaitingRecoveryDecision = false;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final session = await _repository.getActiveSession(profileId);
      if (generation != _loadGeneration) {
        return;
      }
      _activeSession = session;
      _isAwaitingRecoveryDecision = session != null;
      if (session != null) {
        _startTicker();
      }
    } catch (error) {
      if (generation != _loadGeneration) {
        return;
      }
      _error = error;
    } finally {
      if (generation == _loadGeneration) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> start() async {
    final profileId = _profileId;
    if (profileId == null) {
      throw StateError('Select a profile before starting a session.');
    }
    if (_isProcessing) {
      return;
    }
    if (_activeSession != null) {
      throw StateError('A session is already active for this profile.');
    }

    _isProcessing = true;
    _error = null;
    notifyListeners();
    try {
      final activeSession = await _repository.startActiveSession(
        profileId: profileId,
        startTime: _clock().toUtc(),
      );
      if (_profileId != profileId) {
        return;
      }
      _activeSession = activeSession;
      _startTicker();
    } catch (error) {
      _error = error;
      rethrow;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  Future<Session?> stop() async {
    final profileId = _profileId;
    if (profileId == null || _activeSession == null || _isProcessing) {
      return null;
    }

    _isProcessing = true;
    _error = null;
    notifyListeners();
    try {
      final session = await _repository.completeActiveSession(
        profileId: profileId,
        endTime: _clock().toUtc(),
      );
      if (_profileId == profileId) {
        _activeSession = null;
        _isAwaitingRecoveryDecision = false;
        _completionRevision++;
        _ticker?.cancel();
        _ticker = null;
      }
      return session;
    } catch (error) {
      _error = error;
      rethrow;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  Future<void> resumeRecoveredSession() async {
    if (_activeSession == null || !_isAwaitingRecoveryDecision) {
      return;
    }
    _isAwaitingRecoveryDecision = false;
    _startTicker();
    notifyListeners();
  }

  Future<void> refreshActiveSession() async {
    final profileId = _profileId;
    if (profileId == null || _isAwaitingRecoveryDecision) {
      return;
    }

    try {
      final refreshedSession = await _repository.getActiveSession(profileId);
      if (_profileId != profileId) {
        return;
      }
      if (_activeSession != null && refreshedSession == null) {
        _activeSession = null;
        _ticker?.cancel();
        _ticker = null;
        _completionRevision++;
      } else if (_activeSession == null && refreshedSession != null) {
        _activeSession = refreshedSession;
        _isAwaitingRecoveryDecision = true;
        _startTicker();
      }
      _error = null;
      notifyListeners();
    } catch (error) {
      _error = error;
      notifyListeners();
    }
  }

  Future<void> discardRecoveredSession() async {
    final profileId = _profileId;
    if (profileId == null || !_isAwaitingRecoveryDecision || _isProcessing) {
      return;
    }

    _isProcessing = true;
    notifyListeners();
    try {
      await _repository.discardActiveSession(profileId);
      _activeSession = null;
      _isAwaitingRecoveryDecision = false;
      _ticker?.cancel();
      _ticker = null;
    } catch (error) {
      _error = error;
      rethrow;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      notifyListeners();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _activeSession != null) {
      unawaited(refreshActiveSession());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }
}
