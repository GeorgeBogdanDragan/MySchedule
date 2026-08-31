import 'class_event.dart' show normalizeNotificationMinutes;
import 'holiday_period.dart';

class SemesterSettings {
  final DateTime startDate;
  final DateTime endDate;
  final bool weekOneIsOdd;
  final int defaultNotificationMinutes;
  final List<HolidayPeriod> holidayPeriods;

  const SemesterSettings({
    required this.startDate,
    required this.endDate,
    this.weekOneIsOdd = true,
    this.defaultNotificationMinutes = 10,
    this.holidayPeriods = const [],
  });

  factory SemesterSettings.defaults() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return SemesterSettings(
      startDate: DateTime(monday.year, monday.month, monday.day),
      endDate: DateTime(monday.year, monday.month, monday.day + 16 * 7 - 1),
    );
  }

  SemesterSettings copyWith({
    DateTime? startDate,
    DateTime? endDate,
    bool? weekOneIsOdd,
    int? defaultNotificationMinutes,
    List<HolidayPeriod>? holidayPeriods,
  }) {
    return SemesterSettings(
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      weekOneIsOdd: weekOneIsOdd ?? this.weekOneIsOdd,
      defaultNotificationMinutes: normalizeNotificationMinutes(
        defaultNotificationMinutes ?? this.defaultNotificationMinutes,
      ),
      holidayPeriods: holidayPeriods ?? this.holidayPeriods,
    );
  }

  Map<String, dynamic> toJson() => {
    'startDate': startDate.toIso8601String(),
    'endDate': endDate.toIso8601String(),
    'weekOneIsOdd': weekOneIsOdd,
    'defaultNotificationMinutes': defaultNotificationMinutes,
    'holidayPeriods': holidayPeriods.map((period) => period.toJson()).toList(),
  };

  factory SemesterSettings.fromJson(Map<String, dynamic> json) {
    return SemesterSettings(
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      weekOneIsOdd: json['weekOneIsOdd'] as bool? ?? true,
      defaultNotificationMinutes: normalizeNotificationMinutes(
        (json['defaultNotificationMinutes'] as num?)?.toInt() ?? 10,
      ),
      holidayPeriods: (json['holidayPeriods'] as List<dynamic>? ?? const [])
          .map(
            (period) => HolidayPeriod.fromJson(
              Map<String, dynamic>.from(period as Map),
            ),
          )
          .toList(),
    );
  }
}
