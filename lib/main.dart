import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:home_widget/home_widget.dart';
import 'services/app_state.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'screens/today_screen.dart';
import 'screens/week_screen.dart';
import 'screens/all_events_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/event_editor_screen.dart';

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

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  StreamSubscription<Uri?>? _widgetClickSubscription;
  @override
  void initState() {
    super.initState();
    widget.state.addListener(_refresh);
    _bindWidgetLaunch();
  }

  @override
  void dispose() {
    widget.state.removeListener(_refresh);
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
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EventEditorScreen(state: widget.state),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Adaugă oră'),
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
