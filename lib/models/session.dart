class ActiveSession {
  const ActiveSession({
    required this.id,
    required this.profileId,
    required this.startTime,
  });

  final int id;
  final int profileId;
  final DateTime startTime;

  Duration elapsedAt(DateTime instant) {
    final seconds = instant.toUtc().difference(startTime.toUtc()).inSeconds;
    return Duration(seconds: seconds < 0 ? 0 : seconds);
  }
}

class Session {
  const Session({
    required this.id,
    required this.profileId,
    required this.startTime,
    required this.endTime,
    required this.durationSeconds,
  });

  final int id;
  final int profileId;
  final DateTime startTime;
  final DateTime endTime;
  final int durationSeconds;

  Duration get duration => Duration(seconds: durationSeconds);
}
