import 'class_event.dart' show normalizeNotificationMinutes;

/// Activități care au loc într-o singură zi: examene, verificări, colocvii,
/// restanțe, consultații, ședințe etc.
enum SpecialKind {
  exam,
  verification,
  colloquium,
  reexam,
  consultation,
  meeting,
  other,
}

/// Rolul în comisie la examen sau verificare.
enum ExamRole { none, titular, assistant }

String specialKindLabel(SpecialKind k) => switch (k) {
  SpecialKind.exam => 'Examen',
  SpecialKind.verification => 'Verificare',
  SpecialKind.colloquium => 'Colocviu',
  SpecialKind.reexam => 'Restanță / reexaminare',
  SpecialKind.consultation => 'Consultații',
  SpecialKind.meeting => 'Ședință',
  SpecialKind.other => 'Altă activitate',
};

String examRoleLabel(ExamRole r) => switch (r) {
  ExamRole.none => '',
  ExamRole.titular => 'titular',
  ExamRole.assistant => 'asistent',
};

bool isEvaluationKindOf(SpecialKind k) =>
    k == SpecialKind.exam ||
    k == SpecialKind.verification ||
    k == SpecialKind.colloquium ||
    k == SpecialKind.reexam;

class SpecialEvent {
  final String id;
  final DateTime date;
  final int startMinutes;
  final int endMinutes;
  final String title;
  final SpecialKind kind;
  final ExamRole role;
  final String specialization;
  final String studyYear;
  final String room;
  final String notes;
  final int notificationMinutes;

  const SpecialEvent({
    required this.id,
    required this.date,
    required this.startMinutes,
    required this.endMinutes,
    required this.title,
    this.kind = SpecialKind.exam,
    this.role = ExamRole.none,
    this.specialization = '',
    this.studyYear = '',
    this.room = '',
    this.notes = '',
    this.notificationMinutes = 10,
  });

  SpecialEvent copyWith({
    String? id,
    DateTime? date,
    int? startMinutes,
    int? endMinutes,
    String? title,
    SpecialKind? kind,
    ExamRole? role,
    String? specialization,
    String? studyYear,
    String? room,
    String? notes,
    int? notificationMinutes,
  }) => SpecialEvent(
    id: id ?? this.id,
    date: date ?? this.date,
    startMinutes: startMinutes ?? this.startMinutes,
    endMinutes: endMinutes ?? this.endMinutes,
    title: title ?? this.title,
    kind: kind ?? this.kind,
    role: role ?? this.role,
    specialization: specialization ?? this.specialization,
    studyYear: studyYear ?? this.studyYear,
    room: room ?? this.room,
    notes: notes ?? this.notes,
    notificationMinutes: normalizeNotificationMinutes(
      notificationMinutes ?? this.notificationMinutes,
    ),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': _d(date),
    'startMinutes': startMinutes,
    'endMinutes': endMinutes,
    'title': title,
    'kind': kind.name,
    'role': role.name,
    'specialization': specialization,
    'studyYear': studyYear,
    'room': room,
    'notes': notes,
    'notificationMinutes': notificationMinutes,
  };

  factory SpecialEvent.fromJson(Map<String, dynamic> j) => SpecialEvent(
    id: j['id'] as String,
    date: parseDay(j['date'] as String),
    startMinutes: (j['startMinutes'] as num).toInt(),
    endMinutes: (j['endMinutes'] as num).toInt(),
    title: j['title'] as String? ?? '',
    kind: SpecialKind.values.asNameMap()[j['kind']] ?? SpecialKind.other,
    role: ExamRole.values.asNameMap()[j['role']] ?? ExamRole.none,
    specialization: j['specialization'] as String? ?? '',
    studyYear: j['studyYear'] as String? ?? '',
    room: j['room'] as String? ?? '',
    notes: j['notes'] as String? ?? '',
    notificationMinutes: normalizeNotificationMinutes(
      (j['notificationMinutes'] as num?)?.toInt() ?? 10,
    ),
  );
}

/// O schimbare a unei ore săptămânale într-o singură zi: anulată sau mutată.
class ClassException {
  final String id;
  final String eventId;
  final DateTime date; // data inițială a orei
  final bool cancelled;
  final DateTime? newDate;
  final int? newStartMinutes;
  final int? newEndMinutes;
  final String? newRoom;
  final String note;

  const ClassException({
    required this.id,
    required this.eventId,
    required this.date,
    this.cancelled = false,
    this.newDate,
    this.newStartMinutes,
    this.newEndMinutes,
    this.newRoom,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'eventId': eventId,
    'date': _d(date),
    'cancelled': cancelled,
    if (newDate != null) 'newDate': _d(newDate!),
    if (newStartMinutes != null) 'newStartMinutes': newStartMinutes,
    if (newEndMinutes != null) 'newEndMinutes': newEndMinutes,
    if (newRoom != null) 'newRoom': newRoom,
    'note': note,
  };

  factory ClassException.fromJson(Map<String, dynamic> j) => ClassException(
    id: j['id'] as String,
    eventId: j['eventId'] as String,
    date: parseDay(j['date'] as String),
    cancelled: j['cancelled'] as bool? ?? false,
    newDate: j['newDate'] == null ? null : parseDay(j['newDate'] as String),
    newStartMinutes: (j['newStartMinutes'] as num?)?.toInt(),
    newEndMinutes: (j['newEndMinutes'] as num?)?.toInt(),
    newRoom: j['newRoom'] as String?,
    note: j['note'] as String? ?? '',
  );
}

String _d(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String dayKey(DateTime d) => _d(d);

DateTime parseDay(String s) {
  final p = s.substring(0, 10).split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}
