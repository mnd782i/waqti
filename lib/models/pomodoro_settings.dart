class PomodoroSettings {
  final int focusMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int sessionsBeforeLongBreak;

  const PomodoroSettings({
    this.focusMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.sessionsBeforeLongBreak = 4,
  });

  PomodoroSettings copyWith({
    int? focusMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? sessionsBeforeLongBreak,
  }) {
    return PomodoroSettings(
      focusMinutes: focusMinutes ?? this.focusMinutes,
      shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
      longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
      sessionsBeforeLongBreak:
          sessionsBeforeLongBreak ?? this.sessionsBeforeLongBreak,
    );
  }

  Map<String, dynamic> toJson() => {
        'focusMinutes': focusMinutes,
        'shortBreakMinutes': shortBreakMinutes,
        'longBreakMinutes': longBreakMinutes,
        'sessionsBeforeLongBreak': sessionsBeforeLongBreak,
      };

  factory PomodoroSettings.fromJson(Map<String, dynamic> json) {
    return PomodoroSettings(
      focusMinutes: (json['focusMinutes'] as int?) ?? 25,
      shortBreakMinutes: (json['shortBreakMinutes'] as int?) ?? 5,
      longBreakMinutes: (json['longBreakMinutes'] as int?) ?? 15,
      sessionsBeforeLongBreak: (json['sessionsBeforeLongBreak'] as int?) ?? 4,
    );
  }
}

class PomodoroStats {
  final String dateKey;
  final int completedSessions;
  final int totalFocusMinutes;

  const PomodoroStats({
    required this.dateKey,
    this.completedSessions = 0,
    this.totalFocusMinutes = 0,
  });

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'completedSessions': completedSessions,
        'totalFocusMinutes': totalFocusMinutes,
      };

  factory PomodoroStats.fromJson(Map<String, dynamic> json) {
    return PomodoroStats(
      dateKey: json['dateKey'] as String,
      completedSessions: (json['completedSessions'] as int?) ?? 0,
      totalFocusMinutes: (json['totalFocusMinutes'] as int?) ?? 0,
    );
  }
}
