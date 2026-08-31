enum WeekPattern { every, odd, even }

enum ActivityType { course, seminar, laboratory, other }

/// Converts any legacy or imported value to one of the supported choices:
/// Off (0), 5 minutes, or the hard maximum of 10 minutes.
int normalizeNotificationMinutes(int minutes) {
  if (minutes <= 0) return 0;
  return minutes <= 5 ? 5 : 10;
}

class ClassEvent {
  final String id;
  final String subject;
  final String specialization;
  final String studyYear;
  final ActivityType activityType;
  final int weekday; // DateTime.monday ... DateTime.sunday
  final int startMinutes;
  final int endMinutes;
  final String room;
  final WeekPattern weekPattern;
  final String notes;
  final bool notificationEnabled;
  final int notificationMinutes;

  const ClassEvent({
    required this.id,
    required this.subject,
    required this.specialization,
    required this.studyYear,
    required this.activityType,
    required this.weekday,
    required this.startMinutes,
    required this.endMinutes,
    required this.room,
    required this.weekPattern,
    this.notes = '',
    this.notificationEnabled = true,
    this.notificationMinutes = 10,
  });

  ClassEvent copyWith({
    String? id,
    String? subject,
    String? specialization,
    String? studyYear,
    ActivityType? activityType,
    int? weekday,
    int? startMinutes,
    int? endMinutes,
    String? room,
    WeekPattern? weekPattern,
    String? notes,
    bool? notificationEnabled,
    int? notificationMinutes,
  }) {
    return ClassEvent(
      id: id ?? this.id,
      subject: subject ?? this.subject,
      specialization: specialization ?? this.specialization,
      studyYear: studyYear ?? this.studyYear,
      activityType: activityType ?? this.activityType,
      weekday: weekday ?? this.weekday,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      room: room ?? this.room,
      weekPattern: weekPattern ?? this.weekPattern,
      notes: notes ?? this.notes,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      notificationMinutes: normalizeNotificationMinutes(
        notificationMinutes ?? this.notificationMinutes,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'subject': subject,
    'specialization': specialization,
    'studyYear': studyYear,
    'activityType': activityType.name,
    'weekday': weekday,
    'startMinutes': startMinutes,
    'endMinutes': endMinutes,
    'room': room,
    'weekPattern': weekPattern.name,
    'notes': notes,
    'notificationEnabled': notificationEnabled,
    'notificationMinutes': notificationMinutes,
  };

  factory ClassEvent.fromJson(Map<String, dynamic> json) {
    return ClassEvent(
      id: json['id'] as String,
      subject: json['subject'] as String,
      specialization: json['specialization'] as String,
      studyYear: json['studyYear'] as String,
      activityType: ActivityType.values.byName(
        json['activityType'] as String? ?? 'course',
      ),
      weekday: (json['weekday'] as num).toInt(),
      startMinutes: (json['startMinutes'] as num).toInt(),
      endMinutes: (json['endMinutes'] as num).toInt(),
      room: json['room'] as String,
      weekPattern: WeekPattern.values.byName(
        json['weekPattern'] as String? ?? 'every',
      ),
      notes: json['notes'] as String? ?? '',
      notificationEnabled: json['notificationEnabled'] as bool? ?? true,
      notificationMinutes: normalizeNotificationMinutes(
        (json['notificationMinutes'] as num?)?.toInt() ?? 10,
      ),
    );
  }
}
