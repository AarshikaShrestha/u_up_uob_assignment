class HistoryModel {
  final int id;
  final int? alarmId;
  final String alarmTime;
  final String alarmLabel;
  final String challengeType;
  final String difficulty;
  final int timeTakenSeconds;
  final int accuracyPercent;
  final int snoozeCount;
  final String status;
  final int xpEarned;
  final String completedAt;

  HistoryModel({
    required this.id,
    this.alarmId,
    required this.alarmTime,
    required this.alarmLabel,
    required this.challengeType,
    required this.difficulty,
    required this.timeTakenSeconds,
    this.accuracyPercent = 100,
    this.snoozeCount = 0,
    this.status = 'Completed',
    this.xpEarned = 40,
    required this.completedAt,
  });

  factory HistoryModel.fromJson(Map<String, dynamic> json) {
    return HistoryModel(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id'].toString()) ?? 1,
      alarmId: json['alarm_id'],
      alarmTime: json['alarm_time'] ?? '07:00 AM',
      alarmLabel: json['alarm_label'] ?? 'Alarm',
      challengeType: json['challenge_type'] ?? 'math',
      difficulty: json['difficulty'] ?? 'Medium',
      timeTakenSeconds: json['time_taken_seconds'] ?? 30,
      accuracyPercent: json['accuracy_percent'] ?? 100,
      snoozeCount: json['snooze_count'] ?? 0,
      status: json['status'] ?? 'Completed',
      xpEarned: json['xp_earned'] ?? 40,
      completedAt: json['completed_at'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'alarm_id': alarmId,
    'alarm_time': alarmTime,
    'alarm_label': alarmLabel,
    'challenge_type': challengeType,
    'difficulty': difficulty,
    'time_taken_seconds': timeTakenSeconds,
    'accuracy_percent': accuracyPercent,
    'snooze_count': snoozeCount,
    'status': status,
    'xp_earned': xpEarned,
    'completed_at': completedAt,
  };
}
