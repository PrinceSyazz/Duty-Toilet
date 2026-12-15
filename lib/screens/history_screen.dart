import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/duty_card.dart';
import '../widgets/screen_heading.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeading(
                eyebrow: 'The archive',
                title: 'History',
                description: 'Your sessions will have a home right here.',
              ),
              const SizedBox(height: 24),
              DutyCard(
                padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
                child: Column(
                  children: [
                    Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        color: DutyColors.cream,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: const Icon(
                        Icons.event_note_rounded,
                        color: DutyColors.orange,
                        size: 48,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Nothing here yet!',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your sessions will appear here once tracking is '
                      'available. No made-up stats, promise.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    const _ComingSoonTag(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComingSoonTag extends StatelessWidget {
  const _ComingSoonTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: DutyColors.cream,
        borderRadius: BorderRadius.circular(30),
      ),
      child: const Text(
        'HISTORY · PHASE 4',
        style: TextStyle(
          color: DutyColors.brown,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}
