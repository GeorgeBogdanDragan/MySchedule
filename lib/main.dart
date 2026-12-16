import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:home_widget/home_widget.dart';
import 'services/app_state.dart';
import 'services/background_sync.dart';
import 'services/update_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'screens/today_screen.dart';
import 'screens/week_screen.dart';
import 'screens/all_events_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/event_editor_screen.dart';
import 'screens/special_editor_screen.dart';
import 'models/special_event.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ro_RO');
  final notifications = NotificationService();
  await notifications.initialize();
  final state = AppState(
    storage: StorageService(),
    notifications: notifications,
  );
  await state.load();
  try {
    await registerBackgroundSync();
  } catch (_) {}
  runApp(MyScheduleApp(state: state));
}

class MyScheduleApp extends StatelessWidget {
  final AppState state;
  const MyScheduleApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MySchedule',
      locale: const Locale('ro', 'RO'),
      supportedLocales: const [Locale('ro', 'RO'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: ThemeMode.system,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF7C4DFF),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF9B7BFF),
        brightness: Brightness.dark,
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: HomeShell(state: state),
    );
  }
}

class HomeShell extends StatefulWidget {
  final AppState state;
  const HomeShell({super.key, required this.state});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int index = 0;
  StreamSubscription<Uri?>? _widgetClickSubscription;
  @override
  void initState() {
    super.initState();
    widget.state.addListener(_refresh);
    WidgetsBinding.instance.addObserver(this);
    _bindWidgetLaunch();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdate());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      widget.state.syncNow();
      widget.state.refreshCalendar();
    }
  }

  Future<void> _add() async {
    final kind = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.event_repeat),
              title: const Text('Oră săptămânală'),
              subtitle: const Text('Curs, seminar, laborator din orar'),
              onTap: () => Navigator.pop(ctx, 'weekly'),
            ),
            ListTile(
              leading: const Icon(Icons.assignment_turned_in_outlined),
              title: const Text('Examen sau verificare'),
              subtitle: const Text('Ca titular sau asistent'),
              onTap: () => Navigator.pop(ctx, 'exam'),
            ),
            ListTile(
              leading: const Icon(Icons.event_note_outlined),
              title: const Text('Altă activitate'),
              subtitle: const Text('Consultații, ședință, susținere...'),
              onTap: () => Navigator.pop(ctx, 'other'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || kind == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => kind == 'weekly'
            ? EventEditorScreen(state: widget.state)
            : SpecialEditorScreen(
                state: widget.state,
                initialKind: kind == 'exam' ? SpecialKind.exam : SpecialKind.consultation,
              ),
      ),
    );
  }

  Future<void> _checkUpdate() async {
    UpdateInfo? info;
    try {
      info = await UpdateService.check();
    } catch (_) {
      return;
    }
    if (info == null || !mounted) return;
    final u = info;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Versiune nouă MySchedule'),
        content: Text(
          'Este disponibilă versiunea ${u.versionName} (build ${u.versionCode}).'
          '${u.notes.isEmpty ? '' : '\n\n${u.notes}'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Mai târziu'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Actualizează'),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Se descarcă actualizarea…')),
    );
    final r = await UpdateService.install(u.url);
    if (r == 'permission') {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Permite „Instalare aplicații necunoscute” pentru MySchedule, apoi apasă din nou Actualizează în Setări.',
          ),
          duration: Duration(seconds: 8),
        ),
      );
    } else if (r != 'ok') {
      messenger.showSnackBar(SnackBar(content: Text(r)));
    }
  }

  @override
  void dispose() {
    widget.state.removeListener(_refresh);
    WidgetsBinding.instance.removeObserver(this);
    _widgetClickSubscription?.cancel();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _bindWidgetLaunch() {
    HomeWidget.initiallyLaunchedFromHomeWidget().then((uri) {
      if (uri != null && mounted) setState(() => index = 0);
    });
    _widgetClickSubscription = HomeWidget.widgetClicked.listen((uri) {
      if (mounted) setState(() => index = 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      TodayScreen(state: widget.state),
      WeekScreen(state: widget.state),
      AllEventsScreen(state: widget.state),
      SettingsScreen(state: widget.state),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'MySchedule',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: pages[index],
      floatingActionButton: index == 3
          ? null
          : FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('Adaugă'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() => index = v),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Azi',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_week_outlined),
            selectedIcon: Icon(Icons.view_week),
            label: 'Săptămână',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: 'Orar',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Setări',
          ),
        ],
      ),
    );
  }
}
