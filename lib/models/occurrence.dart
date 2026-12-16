import 'class_event.dart';
import 'special_event.dart';

enum OccurrenceSource { weekly, special, calendar }

/// O apariție concretă, cu dată și oră: o oră din orar, un examen sau un
/// eveniment din calendarul telefonului.
class Occurrence {
  final String key;
  final DateTime start;
  final DateTime end;
  final String title;
  final String typeLabel;
  final String group; // specializare + an
  final String room;
  final String notes;
  final OccurrenceSource source;
  final ClassEvent? event;
  final SpecialEvent? special;
  final ClassException? exception;
  final bool cancelled;
  final bool moved;
  final int notificationMinutes;

  const Occurrence({
    required this.key,
    required this.start,
    required this.end,
    required this.title,
    required this.typeLabel,
    required this.group,
    required this.room,
    required this.source,
    this.notes = '',
    this.event,
    this.special,
    this.exception,
    this.cancelled = false,
    this.moved = false,
    this.notificationMinutes = 0,
  });

  bool get isEvaluation =>
      special != null && isEvaluationKind(special!.kind);

  static bool isEvaluationKind(SpecialKind k) => isEvaluationKindOf(k);
}

String activityTypeLabel(ActivityType t) => switch (t) {
  ActivityType.course => 'Curs',
  ActivityType.seminar => 'Seminar',
  ActivityType.laboratory => 'Laborator',
  ActivityType.other => 'Activitate',
};
