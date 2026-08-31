class HolidayPeriod {
  final String name;
  final DateTime startDate;
  final DateTime endDate;

  const HolidayPeriod({
    required this.name,
    required this.startDate,
    required this.endDate,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'startDate': startDate.toIso8601String(),
    'endDate': endDate.toIso8601String(),
  };

  factory HolidayPeriod.fromJson(Map<String, dynamic> json) {
    return HolidayPeriod(
      name: json['name'] as String? ?? 'Zi liberă',
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
    );
  }
}
