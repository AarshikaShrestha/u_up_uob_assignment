class AlarmModel {
  final int? id;
  final String time; // e.g. "07:00 AM"
  final String label;
  final bool isEnabled;
  final String repeatDays; // e.g. "Mon,Tue,Wed,Thu,Fri"
  final String sound;
  final String? soundUri;
  final double volume;
  final bool vibrate;
  final String challengeType; // "math", "memory", "word", "puzzle"
  final String difficulty; // "Easy", "Medium", "Hard", "Nightmare"
  final int snoozeLimit;
  final int snoozeDurationMinutes;

  AlarmModel({
    this.id,
    required this.time,
    this.label = 'Alarm',
    this.isEnabled = true,
    this.repeatDays = 'Mon,Tue,Wed,Thu,Fri',
    this.sound = 'Cheerful Morning',
    this.soundUri,
    this.volume = 0.85,
    this.vibrate = true,
    this.challengeType = 'math',
    this.difficulty = 'Medium',
    this.snoozeLimit = 3,
    this.snoozeDurationMinutes = 5,
  });

  factory AlarmModel.fromJson(Map<String, dynamic> json) {
    final parsedLabel = json['label']?.toString().trim() ?? '';
    return AlarmModel(
      id: json['id'] != null
          ? (json['id'] is int
                ? json['id']
                : int.tryParse(json['id'].toString()))
          : null,
      time: json['time'] ?? '07:00 AM',
      label: parsedLabel.isEmpty ? 'Alarm' : parsedLabel,
      isEnabled: json['is_enabled'] == 1 || json['is_enabled'] == true,
      repeatDays: json['repeat_days'] ?? 'Mon,Tue,Wed,Thu,Fri',
      sound: json['sound'] ?? 'Cheerful Morning',
      soundUri: json['sound_uri'] as String?,
      volume: json['volume'] != null
          ? (json['volume'] as num).toDouble()
          : 0.85,
      vibrate: json['vibrate'] == 1 || json['vibrate'] == true,
      challengeType: json['challenge_type'] ?? 'math',
      difficulty: json['difficulty'] ?? 'Medium',
      snoozeLimit: json['snooze_limit'] ?? 3,
      snoozeDurationMinutes: json['snooze_duration_minutes'] ?? 5,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'time': time,
      'label': label,
      'is_enabled': isEnabled ? 1 : 0,
      'repeat_days': repeatDays,
      'sound': sound,
      if (soundUri != null) 'sound_uri': soundUri,
      'volume': volume,
      'vibrate': vibrate ? 1 : 0,
      'challenge_type': challengeType,
      'difficulty': difficulty,
      'snooze_limit': snoozeLimit,
      'snooze_duration_minutes': snoozeDurationMinutes,
    };
  }

  AlarmModel copyWith({
    int? id,
    String? time,
    String? label,
    bool? isEnabled,
    String? repeatDays,
    String? sound,
    String? soundUri,
    bool clearSoundUri = false,
    double? volume,
    bool? vibrate,
    String? challengeType,
    String? difficulty,
    int? snoozeLimit,
    int? snoozeDurationMinutes,
  }) {
    return AlarmModel(
      id: id ?? this.id,
      time: time ?? this.time,
      label: label ?? this.label,
      isEnabled: isEnabled ?? this.isEnabled,
      repeatDays: repeatDays ?? this.repeatDays,
      sound: sound ?? this.sound,
      soundUri: clearSoundUri ? null : soundUri ?? this.soundUri,
      volume: volume ?? this.volume,
      vibrate: vibrate ?? this.vibrate,
      challengeType: challengeType ?? this.challengeType,
      difficulty: difficulty ?? this.difficulty,
      snoozeLimit: snoozeLimit ?? this.snoozeLimit,
      snoozeDurationMinutes:
          snoozeDurationMinutes ?? this.snoozeDurationMinutes,
    );
  }
}
