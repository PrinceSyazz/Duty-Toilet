import 'dart:async';

import 'package:flutter/material.dart';

import '../state/timer_store.dart';
import '../theme/app_theme.dart';
import '../widgets/duty_card.dart';
import '../widgets/screen_heading.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.onNavigate,
    required this.timerStore,
    super.key,
  });

  final ValueChanged<int> onNavigate;
  final TimerStore timerStore;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _recoveryDialogOpen = false;

  @override
  void initState() {
    super.initState();
    widget.timerStore.addListener(_handleTimerChanged);
    _handleTimerChanged();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.timerStore != widget.timerStore) {
      oldWidget.timerStore.removeListener(_handleTimerChanged);
      widget.timerStore.addListener(_handleTimerChanged);
      _handleTimerChanged();
    }
  }

  @override
  void dispose() {
    widget.timerStore.removeListener(_handleTimerChanged);
    super.dispose();
  }

  void _handleTimerChanged() {
    if (!mounted ||
        !widget.timerStore.isAwaitingRecoveryDecision ||
        _recoveryDialogOpen) {
      return;
    }
    _recoveryDialogOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _recoveryDialogOpen = false;
        return;
      }
      unawaited(_showRecoveryPrompt());
    });
  }

  Future<void> _showRecoveryPrompt() async {
    try {
      final shouldResume = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('An unfinished session was found.'),
          content: AnimatedBuilder(
            animation: widget.timerStore,
            builder: (context, _) => Text(
              'Elapsed time: ${_formatDuration(widget.timerStore.elapsed)}',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Discard'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: DutyColors.sunshine,
                foregroundColor: DutyColors.ink,
              ),
              child: const Text('Resume'),
            ),
          ],
        ),
      );
      if (!mounted) {
        return;
      }
      if (shouldResume == true) {
        await widget.timerStore.resumeRecoveredSession();
      } else if (shouldResume == false) {
        await widget.timerStore.discardRecoveredSession();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not recover the session: $error')),
        );
      }
    } finally {
      _recoveryDialogOpen = false;
      if (mounted && widget.timerStore.isAwaitingRecoveryDecision) {
        _handleTimerChanged();
      }
    }
  }

  Future<void> _startTimer() async {
    try {
      await widget.timerStore.start();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start the timer: $error')),
        );
      }
    }
  }

  Future<void> _stopTimer() async {
    try {
      await widget.timerStore.stop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save this session: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _HomeSwipeListener(
      key: const Key('home-swipe-surface'),
      onSwipeLeft: () => widget.onNavigate(2),
      child: _PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ScreenHeading(
              eyebrow: 'Your own little corner',
              title: 'Your time, your throne.',
              description:
                  'Start whenever you settle in. We’ll keep the clock for you.',
            ),
            const SizedBox(height: 22),
            _TimerCard(
              timerStore: widget.timerStore,
              onStart: _startTimer,
              onStop: _stopTimer,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _QuickLink(
                    icon: Icons.calendar_month_rounded,
                    label: 'Session history',
                    onTap: () => widget.onNavigate(1),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickLink(
                    icon: Icons.auto_awesome_rounded,
                    label: 'A fun fact',
                    onTap: () => widget.onNavigate(2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.swipe_left_rounded,
                    color: DutyColors.orange,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Swipe left for a fun fact',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: DutyColors.brown,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimerCard extends StatelessWidget {
  const _TimerCard({
    required this.timerStore,
    required this.onStart,
    required this.onStop,
  });

  final TimerStore timerStore;
  final VoidCallback onStart;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: timerStore,
      builder: (context, _) {
        final isRunning = timerStore.activeSession != null;
        final elapsed = timerStore.elapsed;
        return DutyCard(
          color: DutyColors.sunshine.withValues(alpha: 0.28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: DutyColors.sunshine,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.hourglass_bottom_rounded,
                      color: DutyColors.brown,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      timerStore.isLoading
                          ? 'Checking your timer…'
                          : isRunning
                          ? 'Session in progress'
                          : 'Take your time.',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (isRunning)
                    const Icon(Icons.circle, size: 10, color: DutyColors.green),
                ],
              ),
              const SizedBox(height: 24),
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _formatDuration(elapsed),
                    key: const Key('timer-display'),
                    style: const TextStyle(
                      color: DutyColors.ink,
                      fontSize: 49,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              if (timerStore.error != null) ...[
                Text(
                  'Timer storage error: ${timerStore.error}',
                  style: const TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 12),
              ],
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  key: Key(isRunning ? 'stop-timer' : 'start-timer'),
                  onPressed:
                      timerStore.isLoading ||
                          timerStore.isProcessing ||
                          timerStore.error != null
                      ? null
                      : isRunning
                      ? onStop
                      : onStart,
                  icon: Icon(
                    isRunning ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(isRunning ? 'STOP & SAVE' : 'START'),
                  style: FilledButton.styleFrom(
                    backgroundColor: isRunning
                        ? DutyColors.brown
                        : DutyColors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  isRunning
                      ? 'Timer follows the clock, even when the app is away.'
                      : 'Your session is saved on this device when you stop.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

String _formatDuration(Duration duration) {
  final hours = duration.inHours.toString().padLeft(2, '0');
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$hours:$minutes:$seconds';
}

class _HomeSwipeListener extends StatefulWidget {
  const _HomeSwipeListener({
    required this.onSwipeLeft,
    required this.child,
    super.key,
  });

  final VoidCallback onSwipeLeft;
  final Widget child;

  @override
  State<_HomeSwipeListener> createState() => _HomeSwipeListenerState();
}

class _HomeSwipeListenerState extends State<_HomeSwipeListener> {
  int? _activePointer;
  Offset? _pointerStart;

  void _handlePointerDown(PointerDownEvent event) {
    _activePointer = event.pointer;
    _pointerStart = event.position;
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (event.pointer != _activePointer || _pointerStart == null) {
      return;
    }

    final delta = event.position - _pointerStart!;
    if (delta.dx < -80 && delta.dx.abs() > delta.dy.abs() * 1.25) {
      widget.onSwipeLeft();
    }
    _activePointer = null;
    _pointerStart = null;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _handlePointerDown,
      onPointerUp: _handlePointerUp,
      child: widget.child,
    );
  }
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DutyColors.paper,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: DutyColors.orange, size: 23),
              const SizedBox(height: 12),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageFrame extends StatelessWidget {
  const _PageFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: child,
        ),
      ),
    );
  }
}
