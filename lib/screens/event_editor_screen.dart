import 'package:flutter/material.dart';
import '../models/class_event.dart';
import '../services/app_state.dart';
import '../services/schedule_logic.dart';

class EventEditorScreen extends StatefulWidget {
  final AppState state;
  final ClassEvent? existing;
  const EventEditorScreen({super.key, required this.state, this.existing});

  @override
  State<EventEditorScreen> createState() => _EventEditorScreenState();
}

class _EventEditorScreenState extends State<EventEditorScreen> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController subject;
  late final TextEditingController specialization;
  late final TextEditingController year;
  late final TextEditingController room;
  late final TextEditingController notes;
  late int weekday;
  late int startMinutes;
  late int endMinutes;
  late ActivityType activityType;
  late WeekPattern pattern;
  late bool notificationEnabled;
  late int notificationMinutes;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    subject = TextEditingController(text: e?.subject ?? '');
    specialization = TextEditingController(text: e?.specialization ?? '');
    year = TextEditingController(text: e?.studyYear ?? 'I');
    room = TextEditingController(text: e?.room ?? '');
    notes = TextEditingController(text: e?.notes ?? '');
    weekday = e?.weekday ?? DateTime.monday;
    startMinutes = e?.startMinutes ?? 10 * 60;
    endMinutes = e?.endMinutes ?? 12 * 60;
    activityType = e?.activityType ?? ActivityType.course;
    pattern = e?.weekPattern ?? WeekPattern.every;
    notificationEnabled = e?.notificationEnabled ?? true;
    notificationMinutes = normalizeNotificationMinutes(
      e?.notificationMinutes ??
          widget.state.semester.defaultNotificationMinutes,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Adaugă oră' : 'Editează ora'),
        actions: [
          if (widget.existing != null)
            IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: subject,
              decoration: const InputDecoration(labelText: 'Disciplina'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: specialization,
              decoration: const InputDecoration(labelText: 'Specializare'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: year,
              decoration: const InputDecoration(labelText: 'An / program'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ActivityType>(
              initialValue: activityType,
              decoration: const InputDecoration(labelText: 'Tip activitate'),
              items: ActivityType.values
                  .map(
                    (x) => DropdownMenuItem(
                      value: x,
                      child: Text(_activityLabel(x)),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => activityType = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: weekday,
              decoration: const InputDecoration(labelText: 'Zi'),
              items: List.generate(7, (i) => i + 1)
                  .map(
                    (d) =>
                        DropdownMenuItem(value: d, child: Text(_dayLabel(d))),
                  )
                  .toList(),
              onChanged: (v) => setState(() => weekday = v!),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _TimeField(
                    label: 'Începe',
                    minutes: startMinutes,
                    onChanged: (v) => setState(() => startMinutes = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TimeField(
                    label: 'Se termină',
                    minutes: endMinutes,
                    onChanged: (v) => setState(() => endMinutes = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: room,
              decoration: const InputDecoration(labelText: 'Sala'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<WeekPattern>(
              initialValue: pattern,
              decoration: const InputDecoration(labelText: 'Periodicitate'),
              items: WeekPattern.values
                  .map(
                    (x) => DropdownMenuItem(
                      value: x,
                      child: Text(_patternLabel(x)),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => pattern = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: notes,
              decoration: const InputDecoration(
                labelText: 'Observații (opțional)',
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Notificare înainte de oră'),
              subtitle: const Text('Maximum 10 minute înainte'),
              value: notificationEnabled,
              onChanged: (v) => setState(() => notificationEnabled = v),
            ),
            if (notificationEnabled)
              DropdownButtonFormField<int>(
                initialValue: notificationMinutes == 0
                    ? 10
                    : notificationMinutes,
                decoration: const InputDecoration(labelText: 'Cu cât înainte'),
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5 minute')),
                  DropdownMenuItem(value: 10, child: Text('10 minute')),
                ],
                onChanged: (v) => setState(() => notificationMinutes = v ?? 10),
              ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Salvează'),
            ),
          ],
        ),
      ),
    );
  }

  String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Câmp obligatoriu' : null;

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;
    if (endMinutes <= startMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ora de final trebuie să fie după ora de început.'),
        ),
      );
      return;
    }
    final event = ClassEvent(
      id: widget.existing?.id ?? '',
      subject: subject.text.trim(),
      specialization: specialization.text.trim(),
      studyYear: year.text.trim(),
      activityType: activityType,
      weekday: weekday,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      room: room.text.trim(),
      weekPattern: pattern,
      notes: notes.text.trim(),
      notificationEnabled: notificationEnabled,
      notificationMinutes: notificationEnabled
          ? normalizeNotificationMinutes(notificationMinutes)
          : 0,
    );
    final error = await widget.state.saveEvent(
      event,
      editingId: widget.existing?.id,
    );
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    await widget.state.deleteEvent(widget.existing!.id);
    if (mounted) Navigator.of(context).pop();
  }

  static String _dayLabel(int d) => const [
    'Luni',
    'Marți',
    'Miercuri',
    'Joi',
    'Vineri',
    'Sâmbătă',
    'Duminică',
  ][d - 1];
  static String _patternLabel(WeekPattern p) => switch (p) {
    WeekPattern.every => 'Toate săptămânile',
    WeekPattern.odd => 'Săptămână impară',
    WeekPattern.even => 'Săptămână pară',
  };
  static String _activityLabel(ActivityType t) => switch (t) {
    ActivityType.course => 'Curs',
    ActivityType.seminar => 'Seminar',
    ActivityType.laboratory => 'Laborator',
    ActivityType.other => 'Altul',
  };
}

class _TimeField extends StatelessWidget {
  final String label;
  final int minutes;
  final ValueChanged<int> onChanged;
  const _TimeField({
    required this.label,
    required this.minutes,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
        );
        if (picked != null) onChanged(picked.hour * 60 + picked.minute);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Text(ScheduleLogic.hhmm(minutes)),
      ),
    );
  }
}
