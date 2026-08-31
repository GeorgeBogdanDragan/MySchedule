import '../models/class_event.dart';
import '../models/holiday_period.dart';
import '../models/semester_settings.dart';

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
    return currentCalendarDay.difference(firstCalendarDay).inDays ~/ 7 + 1;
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
