import 'package:flutter_test/flutter_test.dart';
import 'package:myschedule/models/class_event.dart';
import 'package:myschedule/models/holiday_period.dart';
import 'package:myschedule/models/semester_settings.dart';
import 'package:myschedule/services/schedule_logic.dart';
import 'package:myschedule/models/special_event.dart';

void main() {
  final semester = SemesterSettings(
    startDate: DateTime(2026, 9, 28),
    endDate: DateTime(2027, 1, 17),
    weekOneIsOdd: true,
  );

  test('week number and parity are correct', () {
    final week1 = ScheduleLogic.semesterWeekStatus(
      DateTime(2026, 9, 28),
      semester,
    );
    final week2 = ScheduleLogic.semesterWeekStatus(
      DateTime(2026, 10, 5),
      semester,
    );
    final week3 = ScheduleLogic.semesterWeekStatus(
      DateTime(2026, 10, 12),
      semester,
    );

    expect((week1?.weekNumber, week1?.parityLabel), (1, 'IMPARĂ'));
    expect((week2?.weekNumber, week2?.parityLabel), (2, 'PARĂ'));
    expect((week3?.weekNumber, week3?.parityLabel), (3, 'IMPARĂ'));
  });

  test('semester boundaries exclude dates before start and after end', () {
    expect(
      ScheduleLogic.semesterWeekStatus(DateTime(2026, 9, 27), semester),
      isNull,
    );
    expect(
      ScheduleLogic.semesterWeekStatus(DateTime(2027, 1, 17), semester),
      isNotNull,
    );
    expect(
      ScheduleLogic.semesterWeekStatus(DateTime(2027, 1, 18), semester),
      isNull,
    );
  });

  test('configured week-one parity is respected', () {
    final evenWeekOne = semester.copyWith(weekOneIsOdd: false);
    expect(
      ScheduleLogic.semesterWeekStatus(
        DateTime(2026, 9, 28),
        evenWeekOne,
      )?.parityLabel,
      'PARĂ',
    );
    expect(
      ScheduleLogic.semesterWeekStatus(
        DateTime(2026, 10, 5),
        evenWeekOne,
      )?.parityLabel,
      'IMPARĂ',
    );
  });

  test('week calculation and date iteration stay correct across DST', () {
    final springSemester = SemesterSettings(
      startDate: DateTime(2027, 3, 1),
      endDate: DateTime(2027, 4, 12),
    );
    final autumnSemester = SemesterSettings(
      startDate: DateTime(2026, 10, 19),
      endDate: DateTime(2026, 11, 2),
    );

    expect(
      ScheduleLogic.semesterWeekStatus(
        DateTime(2027, 3, 29),
        springSemester,
      )?.weekNumber,
      5,
    );
    final autumnDays = ScheduleLogic.semesterDayStatuses(autumnSemester);
    expect(autumnDays, hasLength(15));
    expect(autumnDays.map((day) => day.start).toSet(), hasLength(15));
  });

  test('widget calendar uses the same inclusive semester-day statuses', () {
    final days = ScheduleLogic.semesterDayStatuses(semester);
    final first = days.first;
    final secondWeek = days.firstWhere(
      (day) => day.start == DateTime(2026, 10, 5),
    );

    expect(first.start, DateTime(2026, 9, 28));
    expect((first.week.weekNumber, first.week.parityLabel), (1, 'IMPARĂ'));
    expect(
      (secondWeek.week.weekNumber, secondWeek.week.parityLabel),
      (2, 'PARĂ'),
    );
    expect(days.last.start, DateTime(2027, 1, 17));
  });

  test('single holiday days and holiday periods suppress classes', () {
    const mondayClass = ClassEvent(
      id: 'holiday-test',
      subject: 'Test',
      specialization: 'Management',
      studyYear: 'I',
      activityType: ActivityType.course,
      weekday: DateTime.monday,
      startMinutes: 600,
      endMinutes: 720,
      room: 'D12',
      weekPattern: WeekPattern.every,
    );
    final semesterWithHolidays = semester.copyWith(
      holidayPeriods: [
        HolidayPeriod(
          name: 'Zi legală',
          startDate: DateTime(2026, 10, 5),
          endDate: DateTime(2026, 10, 5),
        ),
        HolidayPeriod(
          name: 'Vacanță',
          startDate: DateTime(2026, 10, 19),
          endDate: DateTime(2026, 10, 25),
        ),
      ],
    );

    expect(
      ScheduleLogic.occursOn(
        mondayClass,
        DateTime(2026, 10, 5),
        semesterWithHolidays,
      ),
      false,
    );
    expect(
      ScheduleLogic.occursOn(
        mondayClass,
        DateTime(2026, 10, 19),
        semesterWithHolidays,
      ),
      false,
    );
    expect(
      ScheduleLogic.occursOn(
        mondayClass,
        DateTime(2026, 10, 12),
        semesterWithHolidays,
      ),
      true,
    );
  });

  test('holiday periods persist in semester settings', () {
    final configured = semester.copyWith(
      holidayPeriods: [
        HolidayPeriod(
          name: 'Vacanță de iarnă',
          startDate: DateTime(2026, 12, 21),
          endDate: DateTime(2027, 1, 3),
        ),
      ],
    );
    final restored = SemesterSettings.fromJson(configured.toJson());

    expect(restored.holidayPeriods, hasLength(1));
    expect(restored.holidayPeriods.single.name, 'Vacanță de iarnă');
    expect(restored.holidayPeriods.single.startDate, DateTime(2026, 12, 21));
    expect(restored.holidayPeriods.single.endDate, DateTime(2027, 1, 3));
  });

  test('odd event only occurs in odd week', () {
    const event = ClassEvent(
      id: 'x',
      subject: 'Test',
      specialization: 'Management',
      studyYear: 'I',
      activityType: ActivityType.course,
      weekday: DateTime.monday,
      startMinutes: 600,
      endMinutes: 720,
      room: 'D12',
      weekPattern: WeekPattern.odd,
    );
    expect(
      ScheduleLogic.occursOn(event, DateTime(2026, 9, 28), semester),
      true,
    );
    expect(
      ScheduleLogic.occursOn(event, DateTime(2026, 10, 5), semester),
      false,
    );
  });

  test('notification lead time only permits off, 5, or 10 minutes', () {
    expect(normalizeNotificationMinutes(-1), 0);
    expect(normalizeNotificationMinutes(0), 0);
    expect(normalizeNotificationMinutes(3), 5);
    expect(normalizeNotificationMinutes(5), 5);
    expect(normalizeNotificationMinutes(7), 10);
    expect(normalizeNotificationMinutes(10), 10);
    expect(normalizeNotificationMinutes(60), 10);
  });

  test('exceptions cancel or move a single class, specials appear on their date', () {
    const event = ClassEvent(
      id: 'c1',
      subject: 'Managementul proiectelor',
      specialization: 'Management',
      studyYear: 'II',
      activityType: ActivityType.seminar,
      weekday: DateTime.monday,
      startMinutes: 600,
      endMinutes: 710,
      room: 'AN 105',
      weekPattern: WeekPattern.every,
    );
    final cancelled = ScheduleLogic.occurrencesForDate(
      DateTime(2026, 10, 12),
      [event],
      semester,
      exceptions: [
        ClassException(id: 'x1', eventId: 'c1', date: DateTime(2026, 10, 12), cancelled: true),
      ],
    );
    expect(cancelled.single.cancelled, true);

    final moved = [
      ClassException(
        id: 'x2',
        eventId: 'c1',
        date: DateTime(2026, 10, 19),
        newDate: DateTime(2026, 10, 21),
        newStartMinutes: 840,
        newEndMinutes: 950,
        newRoom: 'AN 203',
      ),
    ];
    expect(
      ScheduleLogic.occurrencesForDate(DateTime(2026, 10, 19), [event], semester, exceptions: moved),
      isEmpty,
    );
    final wed = ScheduleLogic.occurrencesForDate(DateTime(2026, 10, 21), [event], semester, exceptions: moved);
    expect(wed.single.room, 'AN 203');
    expect(wed.single.start.hour, 14);
    expect(wed.single.moved, true);

    final exam = SpecialEvent(
      id: 's1',
      date: DateTime(2027, 1, 25),
      startMinutes: 540,
      endMinutes: 660,
      title: 'Quality Management',
      kind: SpecialKind.exam,
      role: ExamRole.titular,
    );
    final day = ScheduleLogic.occurrencesForDate(DateTime(2027, 1, 25), [event], semester, specials: [exam]);
    expect(day.single.typeLabel, 'Examen · titular');
    expect(ScheduleLogic.horizon(semester, [exam]), DateTime(2027, 1, 25));
    final restored = SpecialEvent.fromJson(exam.toJson());
    expect(restored.role, ExamRole.titular);
    expect(restored.date, DateTime(2027, 1, 25));
  });

  test('vacation weeks are not counted (UGAL 2026-2027)', () {
    final sem = SemesterSettings(
      startDate: DateTime(2026, 9, 28),
      endDate: DateTime(2027, 1, 22),
      weekOneIsOdd: true,
      defaultNotificationMinutes: 10,
      holidayPeriods: [
        HolidayPeriod(
          name: 'Vacanța de iarnă',
          startDate: DateTime(2026, 12, 19),
          endDate: DateTime(2027, 1, 10),
        ),
      ],
    );
    expect(ScheduleLogic.weekNumber(DateTime(2026, 12, 16), sem), 12);
    expect(ScheduleLogic.weekNumber(DateTime(2027, 1, 11), sem), 13);
    expect(ScheduleLogic.weekNumber(DateTime(2027, 1, 18), sem), 14);
    expect(ScheduleLogic.isOddWeek(DateTime(2027, 1, 14), sem), true);
  });
}

