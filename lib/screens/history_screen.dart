import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/session_repository.dart';
import '../models/session.dart';
import '../theme/app_theme.dart';
import '../utils/history_date_range.dart';
import '../widgets/duty_card.dart';
import '../widgets/screen_heading.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    required this.profileId,
    required this.repository,
    super.key,
  });

  final int profileId;
  final SessionRepository repository;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  HistoryPeriod _period = HistoryPeriod.daily;
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  DateTime _customStart = DateUtils.dateOnly(DateTime.now());
  DateTime _customEnd = DateUtils.dateOnly(DateTime.now());
  List<Session> _sessions = [];
  bool _isLoading = true;
  Object? _error;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profileId != widget.profileId ||
        oldWidget.repository != widget.repository) {
      _loadSessions();
    }
  }

  HistoryDateRange get _currentRange => buildHistoryDateRange(
    period: _period,
    selectedDate: _selectedDate,
    customStart: _customStart,
    customEnd: _customEnd,
  );

  Future<void> _loadSessions() async {
    final generation = ++_loadGeneration;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final range = _currentRange;
      final sessions = await widget.repository.getSessions(
        profileId: widget.profileId,
        startInclusive: range.startInclusive,
        endExclusive: range.endExclusive,
      );
      if (!mounted || generation != _loadGeneration) {
        return;
      }
      setState(() {
        _sessions = sessions;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) {
        return;
      }
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _pickDate({required bool start}) async {
    final initial = start ? _customStart : _customEnd;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateUtils.dateOnly(DateTime.now()),
      helpText: start ? 'Choose start date' : 'Choose end date',
    );
    if (date == null || !mounted) {
      return;
    }

    final selected = DateUtils.dateOnly(date);
    final nextStart = start ? selected : _customStart;
    final nextEnd = start ? _customEnd : selected;
    if (nextEnd.isBefore(nextStart)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End date must be on or after start date.'),
        ),
      );
      return;
    }
    setState(() {
      _period = HistoryPeriod.custom;
      _customStart = nextStart;
      _customEnd = nextEnd;
    });
    _loadSessions();
  }

  void _selectPeriod(HistoryPeriod period) {
    setState(() => _period = period);
    _loadSessions();
  }

  void _movePeriod(int direction) {
    setState(() {
      switch (_period) {
        case HistoryPeriod.daily:
          _selectedDate = _selectedDate.add(Duration(days: direction));
        case HistoryPeriod.weekly:
          _selectedDate = _selectedDate.add(Duration(days: 7 * direction));
        case HistoryPeriod.monthly:
          _selectedDate = DateTime(
            _selectedDate.year,
            _selectedDate.month + direction,
            1,
          );
        case HistoryPeriod.custom:
          final days = _customEnd.difference(_customStart).inDays;
          _customStart = _customStart.add(
            Duration(days: direction * (days + 1)),
          );
          _customEnd = _customEnd.add(Duration(days: direction * (days + 1)));
      }
    });
    _loadSessions();
  }

  String get _rangeLabel {
    final range = _currentRange;
    switch (_period) {
      case HistoryPeriod.daily:
        return DateFormat('EEEE, d MMMM yyyy').format(range.startInclusive);
      case HistoryPeriod.weekly:
        final lastDay = range.endExclusive.subtract(const Duration(days: 1));
        return '${DateFormat('d MMM').format(range.startInclusive)} – '
            '${DateFormat('d MMM yyyy').format(lastDay)}';
      case HistoryPeriod.monthly:
        return DateFormat('MMMM yyyy').format(range.startInclusive);
      case HistoryPeriod.custom:
        final lastDay = range.endExclusive.subtract(const Duration(days: 1));
        return '${DateFormat('d MMM yyyy').format(range.startInclusive)} – '
            '${DateFormat('d MMM yyyy').format(lastDay)}';
    }
  }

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
                description: 'Every completed session, all in one place.',
              ),
              const SizedBox(height: 20),
              SegmentedButton<HistoryPeriod>(
                key: const Key('history-period-selector'),
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: HistoryPeriod.daily, label: Text('Day')),
                  ButtonSegment(
                    value: HistoryPeriod.weekly,
                    label: Text('Week'),
                  ),
                  ButtonSegment(
                    value: HistoryPeriod.monthly,
                    label: Text('Month'),
                  ),
                  ButtonSegment(
                    value: HistoryPeriod.custom,
                    label: Text('Custom'),
                  ),
                ],
                selected: {_period},
                onSelectionChanged: (selected) => _selectPeriod(selected.first),
              ),
              const SizedBox(height: 12),
              if (_period == HistoryPeriod.custom)
                _CustomRangeControls(
                  start: _customStart,
                  end: _customEnd,
                  onPickStart: () => _pickDate(start: true),
                  onPickEnd: () => _pickDate(start: false),
                )
              else
                _RangeNavigation(
                  label: _rangeLabel,
                  onPrevious: () => _movePeriod(-1),
                  onNext: () => _movePeriod(1),
                  onSelect:
                      _period == HistoryPeriod.daily ||
                          _period == HistoryPeriod.weekly ||
                          _period == HistoryPeriod.monthly
                      ? _pickPeriodDate
                      : null,
                ),
              const SizedBox(height: 16),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(36),
                  child: Center(
                    child: CircularProgressIndicator(color: DutyColors.orange),
                  ),
                )
              else if (_error != null)
                _HistoryError(error: _error!, onRetry: _loadSessions)
              else if (_sessions.isEmpty)
                const _EmptyHistory()
              else ...[
                _StatisticsSummary(sessions: _sessions),
                const SizedBox(height: 18),
                ..._sessions.map(
                  (session) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SessionTile(session: session),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickPeriodDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateUtils.dateOnly(DateTime.now()),
    );
    if (date == null || !mounted) {
      return;
    }
    setState(() => _selectedDate = DateUtils.dateOnly(date));
    _loadSessions();
  }
}

class _RangeNavigation extends StatelessWidget {
  const _RangeNavigation({
    required this.label,
    required this.onPrevious,
    required this.onNext,
    required this.onSelect,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          key: const Key('history-previous'),
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
          tooltip: 'Previous period',
        ),
        Expanded(
          child: TextButton(
            onPressed: onSelect,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        IconButton(
          key: const Key('history-next'),
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
          tooltip: 'Next period',
        ),
      ],
    );
  }
}

class _CustomRangeControls extends StatelessWidget {
  const _CustomRangeControls({
    required this.start,
    required this.end,
    required this.onPickStart,
    required this.onPickEnd,
  });

  final DateTime start;
  final DateTime end;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('history-start-date'),
            onPressed: onPickStart,
            icon: const Icon(Icons.calendar_today_rounded, size: 16),
            label: Text('From ${DateFormat('d MMM').format(start)}'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('history-end-date'),
            onPressed: onPickEnd,
            icon: const Icon(Icons.event_rounded, size: 16),
            label: Text('To ${DateFormat('d MMM').format(end)}'),
          ),
        ),
      ],
    );
  }
}

class _StatisticsSummary extends StatelessWidget {
  const _StatisticsSummary({required this.sessions});

  final List<Session> sessions;

  @override
  Widget build(BuildContext context) {
    final durations = sessions.map((session) => session.durationSeconds);
    final totalSeconds = durations.fold<int>(0, (total, item) => total + item);
    final values = durations.toList();
    final averageSeconds = totalSeconds ~/ sessions.length;
    values.sort();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Sessions',
                value: sessions.length.toString(),
                icon: Icons.event_available_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Total time',
                value: _formatDuration(Duration(seconds: totalSeconds)),
                icon: Icons.schedule_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Average',
                value: _formatDuration(Duration(seconds: averageSeconds)),
                icon: Icons.stacked_line_chart_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Longest / shortest',
                value:
                    '${_formatDuration(Duration(seconds: values.last))} / '
                    '${_formatDuration(Duration(seconds: values.first))}',
                icon: Icons.swap_vert_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return DutyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: DutyColors.orange),
          const SizedBox(height: 8),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final localStart = session.startTime.toLocal();
    final localEnd = session.endTime.toLocal();
    return DutyCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: DutyColors.cream,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.wc_rounded, color: DutyColors.orange),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEE, d MMM').format(localStart),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  '${DateFormat('h:mm a').format(localStart)} – '
                  '${DateFormat('h:mm a').format(localEnd)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _formatDuration(session.duration),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: DutyColors.brown,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return DutyCard(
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
            'Your sessions will appear here once you start tracking.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _HistoryError extends StatelessWidget {
  const _HistoryError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return DutyCard(
      child: Column(
        children: [
          Text('Could not load history:\n$error'),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

String _formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final seconds = duration.inSeconds.remainder(60);
  if (hours > 0) {
    return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
  }
  if (minutes > 0) {
    return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
  }
  return '${seconds}s';
}
