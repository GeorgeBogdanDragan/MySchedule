import 'package:flutter/material.dart';
import '../models/class_event.dart';
import '../services/schedule_logic.dart';

class EventCard extends StatelessWidget {
  final ClassEvent event;
  final VoidCallback? onTap;
  const EventCard({super.key, required this.event, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 66,
                child: Text(
                  '${ScheduleLogic.hhmm(event.startMinutes)}\n${ScheduleLogic.hhmm(event.endMinutes)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.subject,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${event.specialization} • ${event.studyYear}'),
                    const SizedBox(height: 4),
                    Text('📍 ${event.room}'),
                    if (event.notes.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(event.notes, style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
