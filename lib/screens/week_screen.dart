import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/app_state.dart';
import '../services/schedule_logic.dart';
import '../widgets/event_card.dart';
import 'event_editor_screen.dart';

class WeekScreen extends StatefulWidget {
  final AppState state;
  const WeekScreen({super.key, required this.state});

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  late DateTime anchor;
  @override
  void initState() {
    super.initState();
    anchor = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final monday = ScheduleLogic.mondayOf(anchor);
    final semesterWeek = ScheduleLogic.semesterWeekStatus(
      anchor,
      widget.state.semester,
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              IconButton(
                onPressed: () => setState(
                  () => anchor = anchor.subtract(const Duration(days: 7)),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      semesterWeek == null
                          ? 'În afara semestrului'
                          : 'Săptămâna ${semesterWeek.weekNumber} • ${semesterWeek.parityLabel}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${DateFormat('d MMM', 'ro_RO').format(monday)} – ${DateFormat('d MMM', 'ro_RO').format(monday.add(const Duration(days: 4)))}',
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => setState(
                  () => anchor = anchor.add(const Duration(days: 7)),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: 5,
            itemBuilder: (_, i) {
              final date = monday.add(Duration(days: i));
              final events = ScheduleLogic.eventsForDate(
                date,
                widget.state.events,
                widget.state.semester,
              );
              final holiday = ScheduleLogic.holidayForDate(
                date,
                widget.state.semester,
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, d MMMM', 'ro_RO').format(date),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (events.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          holiday == null
                              ? 'Liber'
                              : 'Zi liberă • ${holiday.name}',
                        ),
                      ),
                    ...events.map(
                      (e) => EventCard(
                        event: e,
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EventEditorScreen(
                                state: widget.state,
                                existing: e,
                              ),
                            ),
                          );
                          setState(() {});
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
