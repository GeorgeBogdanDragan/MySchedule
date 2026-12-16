import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/holiday_period.dart';
import '../models/semester_settings.dart';
import '../services/app_state.dart';
import '../services/widget_service.dart';
import '../services/update_service.dart';

class SettingsScreen extends StatefulWidget {
  final AppState state;
  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late SemesterSettings draft;
  final _keyCtrl = TextEditingController();
  String _updateMsg = '';
  int _build = 0;

  @override
  void initState() {
    super.initState();
    draft = widget.state.semester;
    _keyCtrl.text = widget.state.syncKey ?? '';
    widget.state.addListener(_onState);
    UpdateService.currentBuild().then((b) {
      if (mounted) setState(() => _build = b);
    });
  }

  void _onState() {
    if (!mounted) return;
    setState(() {
      // După o sincronizare, setările semestrului pot veni din cloud.
      if (!widget.state.syncing) draft = widget.state.semester;
    });
  }

  @override
  void dispose() {
    widget.state.removeListener(_onState);
    _keyCtrl.dispose();
    super.dispose();
  }

  Widget _syncSection(BuildContext context) {
    final st = widget.state;
    final on = st.syncKey != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(on ? Icons.cloud_done_outlined : Icons.cloud_off_outlined),
                const SizedBox(width: 8),
                Text(
                  'Sincronizare cu laptopul',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Scrie cheia personală din pagina de orar de pe laptop. Orarul se actualizează singur pe telefon și în widget.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _keyCtrl,
              decoration: const InputDecoration(labelText: 'Cheie de sincronizare'),
              autocorrect: false,
              enableSuggestions: false,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: st.syncing
                      ? null
                      : () => st.setSyncKey(_keyCtrl.text),
                  icon: const Icon(Icons.link),
                  label: const Text('Salvează cheia'),
                ),
                OutlinedButton.icon(
                  onPressed: st.syncing || !on ? null : st.syncNow,
                  icon: const Icon(Icons.sync),
                  label: Text(st.syncing ? 'Se sincronizează…' : 'Sincronizează acum'),
                ),
              ],
            ),
            if (st.syncStatus.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(st.syncStatus),
            ],
            const Divider(height: 28),
            Text('Versiunea aplicației: build $_build'),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _checkUpdate,
              icon: const Icon(Icons.system_update_alt),
              label: const Text('Verifică actualizări'),
            ),
            if (_updateMsg.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(_updateMsg),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _checkUpdate() async {
    setState(() => _updateMsg = 'Verific…');
    try {
      final info = await UpdateService.check();
      if (info == null) {
        setState(() => _updateMsg = 'Ai deja ultima versiune.');
        return;
      }
      setState(() => _updateMsg = 'Se descarcă build ${info.versionCode}…');
      final r = await UpdateService.install(info.url);
      setState(() => _updateMsg = r == 'ok'
          ? 'Confirmă instalarea în fereastra Android.'
          : r == 'permission'
              ? 'Permite „Instalare aplicații necunoscute” pentru MySchedule și apasă din nou.'
              : r);
    } catch (_) {
      setState(() => _updateMsg = 'Nu pot verifica acum (internet?).');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        _syncSection(context),
        const SizedBox(height: 24),
        Text(
          'Semestru',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Prima zi de curs'),
          subtitle: Text(
            DateFormat('d MMMM yyyy', 'ro_RO').format(draft.startDate),
          ),
          trailing: const Icon(Icons.calendar_today_outlined),
          onTap: () => _pickDate(true),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Ultima zi'),
          subtitle: Text(
            DateFormat('d MMMM yyyy', 'ro_RO').format(draft.endDate),
          ),
          trailing: const Icon(Icons.calendar_today_outlined),
          onTap: () => _pickDate(false),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<bool>(
          initialValue: draft.weekOneIsOdd,
          decoration: const InputDecoration(labelText: 'Săptămâna 1 este'),
          items: const [
            DropdownMenuItem(value: true, child: Text('Impară')),
            DropdownMenuItem(value: false, child: Text('Pară')),
          ],
          onChanged: (v) =>
              setState(() => draft = draft.copyWith(weekOneIsOdd: v)),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          initialValue: draft.defaultNotificationMinutes == 5 ? 5 : 10,
          decoration: const InputDecoration(labelText: 'Notificare implicită'),
          items: const [
            DropdownMenuItem(value: 5, child: Text('5 minute înainte')),
            DropdownMenuItem(
              value: 10,
              child: Text('10 minute înainte (maxim)'),
            ),
          ],
          onChanged: (v) => setState(
            () => draft = draft.copyWith(defaultNotificationMinutes: v),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'MySchedule nu va programa notificări cu mai mult de 10 minute înainte.',
        ),
        const SizedBox(height: 24),
        Text(
          'Zile libere și sărbători',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'În aceste zile sau perioade, orele sunt suspendate și nu se trimit notificări.',
        ),
        const SizedBox(height: 8),
        if (draft.holidayPeriods.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Nu ai adăugat încă zile libere.'),
          ),
        ...draft.holidayPeriods.indexed.map(
          (entry) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_busy_outlined),
            title: Text(entry.$2.name),
            subtitle: Text(_holidayDates(entry.$2)),
            trailing: IconButton(
              tooltip: 'Șterge perioada',
              onPressed: () => _removeHoliday(entry.$1),
              icon: const Icon(Icons.delete_outline),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _addHoliday,
            icon: const Icon(Icons.add),
            label: const Text('Adaugă zi / perioadă liberă'),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _save, child: const Text('Salvează setările')),
        const SizedBox(height: 32),
        Text(
          'Widget Android',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'Tema mov MySchedule. Widgetul afișează automat ora curentă sau următoarea oră din semestru.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            OutlinedButton.icon(
              onPressed: () => WidgetService.pinSmall(),
              icon: const Icon(Icons.widgets_outlined),
              label: const Text('Adaugă 2×2'),
            ),
            OutlinedButton.icon(
              onPressed: () => WidgetService.pinMedium(),
              icon: const Icon(Icons.view_agenda_outlined),
              label: const Text('Adaugă 4×2'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickDate(bool start) async {
    final initial = start ? draft.startDate : draft.endDate;
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (d == null) return;
    setState(
      () => draft = start
          ? draft.copyWith(startDate: d)
          : draft.copyWith(endDate: d),
    );
  }

  Future<void> _addHoliday() async {
    final controller = TextEditingController(text: 'Sărbătoare / zi liberă');
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Denumire'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Ex.: Vacanță de iarnă'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Anulează'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text.trim().isEmpty
                  ? 'Zi liberă'
                  : controller.text.trim(),
            ),
            child: const Text('Continuă'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || !mounted) return;

    final start = await showDatePicker(
      context: context,
      helpText: 'Prima zi liberă',
      initialDate: draft.startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (start == null || !mounted) return;

    final end = await showDatePicker(
      context: context,
      helpText: 'Ultima zi liberă',
      initialDate: start,
      firstDate: start,
      lastDate: DateTime(2040),
    );
    if (end == null || !mounted) return;

    final periods = [
      ...draft.holidayPeriods,
      HolidayPeriod(name: name, startDate: start, endDate: end),
    ]..sort((a, b) => a.startDate.compareTo(b.startDate));
    setState(() => draft = draft.copyWith(holidayPeriods: periods));
  }

  void _removeHoliday(int index) {
    final periods = [...draft.holidayPeriods]..removeAt(index);
    setState(() => draft = draft.copyWith(holidayPeriods: periods));
  }

  String _holidayDates(HolidayPeriod period) {
    final formatter = DateFormat('d MMM yyyy', 'ro_RO');
    final start = formatter.format(period.startDate);
    final end = formatter.format(period.endDate);
    return start == end ? start : '$start – $end';
  }

  Future<void> _save() async {
    if (draft.endDate.isBefore(draft.startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ultima zi trebuie să fie după prima zi.'),
        ),
      );
      return;
    }
    await widget.state.updateSemester(draft);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Setările au fost salvate.')),
      );
    }
  }
}
