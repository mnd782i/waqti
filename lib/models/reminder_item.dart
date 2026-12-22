enum ReminderRepeat { none, daily, weekly }

class ReminderItem {
  final String id;
  final int notificationId;
  final String title;
  final String note;
  final DateTime scheduledAt;
  final ReminderRepeat repeatMode;
  final bool isEnabled;
  final bool soundAsAlarm;

  const ReminderItem({
    required this.id,
    required this.notificationId,
    required this.title,
    this.note = '',
    required this.scheduledAt,
    this.repeatMode = ReminderRepeat.none,
    this.isEnabled = true,
    this.soundAsAlarm = true,
  });

  ReminderItem copyWith({
    String? id,
    int? notificationId,
    String? title,
    String? note,
    DateTime? scheduledAt,
    ReminderRepeat? repeatMode,
    bool? isEnabled,
    bool? soundAsAlarm,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      notificationId: notificationId ?? this.notificationId,
      title: title ?? this.title,
      note: note ?? this.note,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      repeatMode: repeatMode ?? this.repeatMode,
      isEnabled: isEnabled ?? this.isEnabled,
      soundAsAlarm: soundAsAlarm ?? this.soundAsAlarm,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'notificationId': notificationId,
        'title': title,
        'note': note,
        'scheduledAt': scheduledAt.toIso8601String(),
        'repeatMode': repeatMode.name,
        'isEnabled': isEnabled,
        'soundAsAlarm': soundAsAlarm,
      };

  factory ReminderItem.fromJson(Map<String, dynamic> json) {
    return ReminderItem(
      id: json['id'] as String,
      notificationId: json['notificationId'] as int,
      title: json['title'] as String,
      note: (json['note'] as String?) ?? '',
      scheduledAt: DateTime.parse(json['scheduledAt'] as String),
      repeatMode: ReminderRepeat.values.firstWhere(
        (e) => e.name == json['repeatMode'],
        orElse: () => ReminderRepeat.none,
      ),
      isEnabled: (json['isEnabled'] as bool?) ?? true,
      soundAsAlarm: (json['soundAsAlarm'] as bool?) ?? true,
    );
  }
}
