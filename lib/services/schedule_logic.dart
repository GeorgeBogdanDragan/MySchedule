import '../models/class_event.dart';
import '../models/holiday_period.dart';
import '../models/semester_settings.dart';
import '../models/occurrence.dart';
import '../models/special_event.dart';

class SemesterWeekStatus {
  final int weekNumber;
  final bool isOdd;

  const SemesterWeekStatus({required this.weekNumber, required this.isOdd});

  String get parityLabel => isOdd ? 'IMPARĂ' : 'PARĂ';
}

class SemesterDayStatus {
  final DateTime start;
  final DateTime end;
  final SemesterWeekStatus week;

  const SemesterDayStatus({
    required this.start,
    required this.end,
    required this.week,
  });
}

class ScheduleLogic {
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime nextDate(DateTime d) => DateTime(d.year, d.month, d.day + 1);

  static DateTime mondayOf(DateTime d) {
    final x = dateOnly(d);
    return x.subtract(Duration(days: x.weekday - DateTime.monday));
  }

  static int weekNumber(DateTime date, SemesterSettings semester) {
    final firstMonday = mondayOf(semester.startDate);
    final currentMonday = mondayOf(date);
    final firstCalendarDay = DateTime.utc(
      firstMonday.year,
      firstMonday.month,
      firstMonday.day,
    );
    final currentCalendarDay = DateTime.utc(
      currentMonday.year,
      currentMonday.month,
      currentMonday.day,
    );
    final raw = currentCalendarDay.difference(firstCalendarDay).inDays ~/ 7;
    // Săptămânile de vacanță întregi (luni–vineri libere) nu se numără, ca în
    // structura anului universitar: după vacanța de iarnă continuă numerotarea.
    var skipped = 0;
    for (var i = 0; i < raw; i++) {
      final monday = DateTime(firstMonday.year, firstMonday.month, firstMonday.day + i * 7);
      var allOff = true;
      for (var d = 0; d < 5; d++) {
        final day = DateTime(monday.year, monday.month, monday.day + d);
        if (holidayForDate(day, semester) == null) {
          allOff = false;
          break;
        }
      }
      if (allOff) skipped++;
    }
    return raw - skipped + 1;
  }

  static bool isOddWeek(DateTime date, SemesterSettings semester) {
    final n = weekNumber(date, semester);
    return n.isOdd == semester.weekOneIsOdd;
  }

  static bool isInsideSemester(DateTime date, SemesterSettings semester) {
    final d = dateOnly(date);
    return !d.isBefore(dateOnly(semester.startDate)) &&
        !d.isAfter(dateOnly(semester.endDate));
  }

  static HolidayPeriod? holidayForDate(
    DateTime date,
    SemesterSettings semester,
  ) {
    final day = dateOnly(date);
    for (final period in semester.holidayPeriods) {
      final start = dateOnly(period.startDate);
      final end = dateOnly(period.endDate);
      if (!day.isBefore(start) && !day.isAfter(end)) return period;
    }
    return null;
  }

  /// Returns the semester week for [date], or `null` outside the configured
  /// inclusive semester boundaries. This is the single source used by both
  /// Flutter screens and the data exported to Android widgets.
  static SemesterWeekStatus? semesterWeekStatus(
    DateTime date,
    SemesterSettings semester,
  ) {
    if (!isInsideSemester(date, semester)) return null;
    final week = weekNumber(date, semester);
    return SemesterWeekStatus(
      weekNumber: week,
      isOdd: week.isOdd == semester.weekOneIsOdd,
    );
  }

  static List<SemesterDayStatus> semesterDayStatuses(
    SemesterSettings semester,
  ) {
    var day = dateOnly(semester.startDate);
    final end = dateOnly(semester.endDate);
    final days = <SemesterDayStatus>[];

    while (!day.isAfter(end)) {
      final status = semesterWeekStatus(day, semester);
      if (status != null) {
        final nextDay = nextDate(day);
        days.add(SemesterDayStatus(start: day, end: nextDay, week: status));
      }
      day = nextDate(day);
    }
    return days;
  }

  static bool occursOn(
    ClassEvent event,
    DateTime date,
    SemesterSettings semester,
  ) {
    if (!isInsideSemester(date, semester) ||
        holidayForDate(date, semester) != null ||
        event.weekday != date.weekday) {
      return false;
    }
    final odd = isOddWeek(date, semester);
    return switch (event.weekPattern) {
      WeekPattern.every => true,
      WeekPattern.odd => odd,
      WeekPattern.even => !odd,
    };
  }

  static List<ClassEvent> eventsForDate(
    DateTime date,
    List<ClassEvent> all,
    SemesterSettings semester,
  ) {
    final list = all.where((e) => occursOn(e, date, semester)).toList();
    list.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    return list;
  }

  static DateTime _at(DateTime day, int minutes) => eventDateTime(day, minutes);

  /// Toate aparițiile dintr-o zi: orele săptămânale (cu excepțiile aplicate),
  /// activitățile speciale (examene, verificări...) și, opțional, evenimentele
  /// din calendarul telefonului. Orele anulate apar cu `cancelled = true`.
  static List<Occurrence> occurrencesForDate(
    DateTime date,
    List<ClassEvent> events,
    SemesterSettings semester, {
    List<SpecialEvent> specials = const [],
    List<ClassException> exceptions = const [],
    List<Occurrence> calendar = const [],
  }) {
    final day = dateOnly(date);
    final key = dayKey(day);
    final out = <Occurrence>[];
    final byId = {for (final e in events) e.id: e};

    for (final e in events) {
      if (!occursOn(e, day, semester)) continue;
      ClassException? ex;
      for (final x in exceptions) {
        if (x.eventId == e.id && dayKey(x.date) == key) {
          ex = x;
          break;
        }
      }
      if (ex != null && !ex.cancelled && ex.newDate != null &&
          dayKey(ex.newDate!) != key) {
        continue; // mutată în altă zi
      }
      final start = ex?.newStartMinutes ?? e.startMinutes;
      final end = ex?.newEndMinutes ?? e.endMinutes;
      out.add(_weekly(e, day, start, end, ex));
    }
    // Ore mutate din altă zi în ziua aceasta.
    for (final ex in exceptions) {
      if (ex.cancelled || ex.newDate == null) continue;
      if (dayKey(ex.newDate!) != key || dayKey(ex.date) == key) continue;
      final e = byId[ex.eventId];
      if (e == null) continue;
      out.add(_weekly(
        e,
        day,
        ex.newStartMinutes ?? e.startMinutes,
        ex.newEndMinutes ?? e.endMinutes,
        ex,
      ));
    }
    for (final s in specials) {
      if (dayKey(s.date) != key) continue;
      final role = examRoleLabel(s.role);
      out.add(Occurrence(
        key: 'special:${s.id}',
        start: _at(day, s.startMinutes),
        end: _at(day, s.endMinutes),
        title: s.title,
        typeLabel: role.isEmpty
            ? specialKindLabel(s.kind)
            : '${specialKindLabel(s.kind)} · $role',
        group: [s.specialization, s.studyYear]
            .where((x) => x.trim().isNotEmpty)
            .join(' '),
        room: s.room,
        notes: s.notes,
        source: OccurrenceSource.special,
        special: s,
        notificationMinutes: s.notificationMinutes,
      ));
    }
    out.addAll(calendar.where((c) => dayKey(c.start) == key));
    out.sort((a, b) => a.start.compareTo(b.start));
    return out;
  }

  static Occurrence _weekly(
    ClassEvent e,
    DateTime day,
    int start,
    int end,
    ClassException? ex,
  ) {
    final cancelled = ex?.cancelled ?? false;
    return Occurrence(
      key: 'weekly:${e.id}:${dayKey(day)}',
      start: _at(day, start),
      end: _at(day, end),
      title: e.subject,
      typeLabel: activityTypeLabel(e.activityType),
      group: [e.specialization, e.studyYear]
          .where((x) => x.trim().isNotEmpty)
          .join(' '),
      room: (ex?.newRoom?.trim().isNotEmpty ?? false) ? ex!.newRoom! : e.room,
      notes: (ex?.note.isNotEmpty ?? false) ? ex!.note : e.notes,
      source: OccurrenceSource.weekly,
      event: e,
      exception: ex,
      cancelled: cancelled,
      moved: ex != null && !cancelled,
      notificationMinutes:
          e.notificationEnabled ? e.notificationMinutes : 0,
    );
  }

  /// Ultima zi pentru care merită calculate apariții: sfârșitul semestrului
  /// sau ultimul examen programat, dacă e mai târziu.
  static DateTime horizon(
    SemesterSettings semester,
    List<SpecialEvent> specials,
  ) {
    var end = dateOnly(semester.endDate);
    for (final s in specials) {
      if (s.date.isAfter(end)) end = dateOnly(s.date);
    }
    return end;
  }

  static bool conflicts(
    ClassEvent candidate,
    List<ClassEvent> all, {
    String? ignoreId,
  }) {
    for (final other in all) {
      if (other.id == ignoreId || other.weekday != candidate.weekday) continue;
      final patternsCanMeet =
          other.weekPattern == WeekPattern.every ||
          candidate.weekPattern == WeekPattern.every ||
          other.weekPattern == candidate.weekPattern;
      if (!patternsCanMeet) continue;
      final overlaps =
          candidate.startMinutes < other.endMinutes &&
          candidate.endMinutes > other.startMinutes;
      if (overlaps) return true;
    }
    return false;
  }

  static DateTime eventDateTime(DateTime date, int minutes) {
    return DateTime(
      date.year,
      date.month,
      date.day,
      minutes ~/ 60,
      minutes % 60,
    );
  }

  static String hhmm(int minutes) {
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }
}
