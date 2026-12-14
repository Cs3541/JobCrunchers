import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'models/auth_model.dart';
import 'models/calendar_event_store.dart';
import 'models/job_seeker_profile.dart';
import 'services/interview_alarms.dart';
import 'views/home_screen.dart';
import 'views/login.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();

  runApp(
    MyApp(
      auth: AuthModel(
        firebaseAuth: FirebaseAuth.instance,
        firestore: FirebaseFirestore.instance,
      ),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.auth = const AuthModel(),
  });

  final AuthModel auth;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late CalendarEventStore _eventStore;
  late JobSeekerProfileStore _profileStore;

  bool _entered = false;
  bool _isDarkMode = false;

  @override
  void initState() {
    super.initState();

    _entered = widget.auth.currentUserId != null;
    _createStores();
  }

  void _createStores() {
    final userId = widget.auth.currentUserId;

    final firestore = userId == null
        ? null
        : widget.auth.firestore;

    _eventStore = CalendarEventStore(
      userId: userId,
      firestore: firestore,
    );

    _profileStore = JobSeekerProfileStore(
      userId: userId,
      firestore: firestore,
    );
  }

  void _enter() {
    final oldEventStore = _eventStore;
    final oldProfileStore = _profileStore;

    setState(() {
      _entered = true;
      _createStores();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldEventStore.dispose();
      oldProfileStore.dispose();
    });
  }

  void _toggleDarkMode() {
    setState(() => _isDarkMode = !_isDarkMode);
  }

  Future<void> _logout() async {
    await widget.auth.signOut();

    final oldEventStore = _eventStore;
    final oldProfileStore = _profileStore;

    setState(() {
      _entered = false;
      _eventStore = CalendarEventStore();
      _profileStore = JobSeekerProfileStore();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldEventStore.dispose();
      oldProfileStore.dispose();
    });

    try {
      await InterviewAlarms.cancel();
    } catch (error) {
      debugPrint('Could not clear alarms on logout: $error');
    }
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
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF315C9B),
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF315C9B),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: _isDarkMode
          ? ThemeMode.dark
          : ThemeMode.light,
      home: !_entered
          ? LoginScreen(
              auth: widget.auth,
              onLogin: (_) => _enter(),
              onGuest: _enter,
            )
          : HomeScreen(
              eventStore: _eventStore,
              profileStore: _profileStore,
              auth: widget.auth,
              onLogout: _logout,
              onToggleDarkMode: _toggleDarkMode,
            ),
    );
  }
}