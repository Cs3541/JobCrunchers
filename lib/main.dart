import 'package:flutter/material.dart';

import 'models/auth_model.dart';
import 'models/calendar_event_store.dart';
import 'models/job_seeker_profile.dart';
import 'views/home_screen.dart';
import 'views/login.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.auth = const AuthModel()});

  final AuthModel auth;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  CalendarEventStore _eventStore = CalendarEventStore();
  JobSeekerProfileStore _profileStore = JobSeekerProfileStore();

  bool _entered = false;
  bool _isDarkMode = false;

  void _enter() => setState(() => _entered = true);

  void _toggleDarkMode() {
    setState(() => _isDarkMode = !_isDarkMode);
  }

  // Return to the login screen and start the next session with empty data.
  void _logout() {
    final oldEventStore = _eventStore;
    final oldProfileStore = _profileStore;

    setState(() {
      _entered = false;
      _eventStore = CalendarEventStore();
      _profileStore = JobSeekerProfileStore();
    });

    // Dispose the old stores after HomeScreen has left the tree
    // and removed its listeners.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldEventStore.dispose();
      oldProfileStore.dispose();
    });
  }

  @override
  void dispose() {
    _eventStore.dispose();
    _profileStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Job Crunchers',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF315C9B)),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF315C9B),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: !_entered
          ? LoginScreen(
              auth: widget.auth,
              onLogin: (_) => _enter(),
              onGuest: _enter,
            )
          : HomeScreen(
              eventStore: _eventStore,
              profileStore: _profileStore,
              onLogout: _logout,
              onToggleDarkMode: _toggleDarkMode,
            ),
    );
  }
}
