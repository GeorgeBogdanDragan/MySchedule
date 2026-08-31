import 'dart:convert';

import 'package:home_widget/home_widget.dart';

import '../models/class_event.dart';
import '../models/semester_settings.dart';
import 'schedule_logic.dart';

class WidgetService {
  static const _smallProvider =
      'ro.myschedule.myschedule.MyScheduleSmallWidgetProvider';
  static const _mediumProvider =
      'ro.myschedule.myschedule.MyScheduleMediumWidgetProvider';

  /// Pushes a compact list of future class occurrences to Android's shared
  /// widget storage. The native widget can then select the current/next class
  /// without starting Flutter.
  static Future<void> pinSmall() =>
      HomeWidget.requestPinWidget(qualifiedAndroidName: _smallProvider);

  static Future<void> pinMedium() =>
      HomeWidget.requestPinWidget(qualifiedAndroidName: _mediumProvider);

  static Future<void> sync(
    List<ClassEvent> events,
    SemesterSettings semester,
  ) async {
    final now = DateTime.now();
    final semesterStart = ScheduleLogic.dateOnly(semester.startDate);
    final semesterEnd = ScheduleLogic.dateOnly(semester.endDate);
    var day = ScheduleLogic.dateOnly(now);
    if (day.isBefore(semesterStart)) day = semesterStart;

    final occurrences = <Map<String, dynamic>>[];
    while (!day.isAfter(semesterEnd) && occurrences.length < 180) {
      for (final event in ScheduleLogic.eventsForDate(day, events, semester)) {
        final start = ScheduleLogic.eventDateTime(day, event.startMinutes);
        final end = ScheduleLogic.eventDateTime(day, event.endMinutes);
        if (!end.isAfter(now)) continue;

        occurrences.add({
          'id': event.id,
          'subject': event.subject,
          'specialization': event.specialization,
          'studyYear': event.studyYear,
          'activityType': event.activityType.name,
          'room': event.room,
          'startEpoch': start.millisecondsSinceEpoch,
          'endEpoch': end.millisecondsSinceEpoch,
        });
      }
      day = ScheduleLogic.nextDate(day);
    }

    occurrences.sort(
      (a, b) => (a['startEpoch'] as int).compareTo(b['startEpoch'] as int),
    );

    await HomeWidget.saveWidgetData<String>(
      'myschedule_occurrences',
      jsonEncode(occurrences),
    );
    await HomeWidget.saveWidgetData<String>(
      'myschedule_semester_days',
      jsonEncode(buildSemesterDayPayload(semester)),
    );
    await HomeWidget.saveWidgetData<String>(
      'myschedule_empty_text',
      'Nicio oră programată',
    );
    await Future.wait([
      HomeWidget.updateWidget(qualifiedAndroidName: _smallProvider),
      HomeWidget.updateWidget(qualifiedAndroidName: _mediumProvider),
    ]);
  }

  /// Precomputes every valid semester date with the exact Dart week/parity
  /// logic used by the UI. Android only chooses the entry containing `now`;
  /// it never independently recalculates semester weeks.
  static List<Map<String, dynamic>> buildSemesterDayPayload(
    SemesterSettings semester,
  ) {
    return ScheduleLogic.semesterDayStatuses(semester)
        .map(
          (day) => {
            'startEpoch': day.start.millisecondsSinceEpoch,
            'endEpoch': day.end.millisecondsSinceEpoch,
            'week': day.week.weekNumber,
            'parity': day.week.parityLabel,
          },
        )
        .toList();
  }
}
