import 'package:flutter_test/flutter_test.dart';
import 'package:myschedule/models/class_event.dart';
import 'package:myschedule/models/holiday_period.dart';
import 'package:myschedule/models/semester_settings.dart';
import 'package:myschedule/services/schedule_logic.dart';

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
}
