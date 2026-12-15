import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/duty_card.dart';
import '../widgets/screen_heading.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.onNavigate, super.key});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return _HomeSwipeListener(
      key: const Key('home-swipe-surface'),
      onSwipeLeft: () => onNavigate(2),
      child: _PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ScreenHeading(
              eyebrow: 'Your own little corner',
              title: 'Ready when you are.',
              description:
                  'A comfy place to keep track of your personal pit stops.',
            ),
            const SizedBox(height: 22),
            DutyCard(
              color: DutyColors.sunshine.withValues(alpha: 0.28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(
                      color: DutyColors.sunshine,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.hourglass_bottom_rounded,
                      color: DutyColors.brown,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Your timer is getting\nits seat ready.',
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(fontSize: 23, height: 1.2),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Session timing and daily totals are coming in the next '
                    'build phase.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  const _PhasePill(label: 'TIMER · PHASE 3'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _QuickLink(
                    icon: Icons.calendar_month_rounded,
                    label: 'Session history',
                    onTap: () => onNavigate(1),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickLink(
                    icon: Icons.auto_awesome_rounded,
                    label: 'A fun fact',
                    onTap: () => onNavigate(2),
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

class _PhasePill extends StatelessWidget {
  const _PhasePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: DutyColors.paper.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: DutyColors.brown,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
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
