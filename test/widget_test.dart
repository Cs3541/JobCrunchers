import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_crunchers/main.dart';
import 'package:job_crunchers/models/auth_model.dart';
import 'package:job_crunchers/models/calendar_event_store.dart';
import 'package:job_crunchers/models/job.dart';
import 'package:job_crunchers/models/job_seeker_profile.dart';
import 'package:job_crunchers/models/salary.dart';
import 'package:job_crunchers/views/home_screen.dart';

class _Store {
  String? value;

  AuthModel get model => AuthModel(
    read: () async => value,
    write: (data) async {
      value = data;
    },
    hash: (text, salt) async => base64Encode(utf8.encode('$salt:$text')),
  );

  Future<String> register({
    String name = 'alex',
    String email = 'a@example.com',
    List<String> answers = const ['Oak Grove', 'Sparrow'],
  }) => model.signUp(
    username: name,
    email: email,
    password: 'example-pass',
    answers: answers,
  );
}

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label);

  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pump();
  await tester.pumpAndSettle();
}

Future<void> _openProfile(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Menu'));
  await tester.pumpAndSettle();
  await _tap(tester, 'Profile');
}

Future<void> _openLogout(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Menu'));
  await tester.pumpAndSettle();
  await _tap(tester, 'Log out');
}

Future<void> _fill(WidgetTester tester, List<String> entries) async {
  for (var i = 0; i < entries.length; i++) {
    final field = find.byType(TextField).at(i);

    await tester.ensureVisible(field);
    await tester.enterText(field, entries[i]);
    await tester.pump();
  }
}

void main() {
  test('password and answers are stored as salted hashes', () async {
    String? data;

    final auth = AuthModel(
      read: () async => data,
      write: (value) async {
        data = value;
      },
    );

    await auth.signUp(
      username: 'linda',
      email: 'linda@example.com',
      password: 'unique-demo-pass',
      answers: ['Red Oak', 'Bunny'],
    );

    for (final secret in ['unique-demo-pass', 'red oak', 'bunny']) {
      expect(data!.toLowerCase(), isNot(contains(secret)));
    }

    final challenge = await auth.login('linda', 'unique-demo-pass');

    expect(await auth.verify(challenge, ['red oak', 'bunny']), 'linda');
  }, timeout: const Timeout(Duration(minutes: 2)));

  test(
    'duplicate emails, usernames and missing answers are rejected',
    () async {
      final store = _Store();

      final denied = throwsA(isA<AuthError>());

      await expectLater(store.register(answers: ['oak grove', ' ']), denied);

      expect(store.value, isNull);

      await store.register();

      await expectLater(
        store.register(name: 'Alex', email: 'b@example.com'),
        denied,
      );

      await expectLater(
        store.register(name: 'bob', email: 'A@example.com'),
        denied,
      );
    },
  );

  test('password and both answers are required on subsequent logins', () async {
    final store = _Store();

    await store.register();

    final denied = throwsA(isA<AuthError>());

    await expectLater(store.model.login('alex', 'bad password'), denied);

    final challenge = await store.model.login(
      ' A@example.com ',
      'example-pass',
    );

    await expectLater(
      store.model.verify(challenge, ['wrong', 'sparrow']),
      denied,
    );

    await expectLater(
      store.model.verify(challenge, ['Oak Grove', 'wrong']),
      denied,
    );

    expect(
      await store.model.verify(challenge, ['  OAK    grove ', 'Sparrow']),
      'alex',
    );
  });

  testWidgets('guest can enter without creating an account', (tester) async {
    final store = _Store();

    await tester.pumpWidget(MyApp(auth: store.model));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byTooltip('Menu'), findsNothing);

    await _tap(tester, 'Login as Guest');

    expect(find.text('This week'), findsOneWidget);
    expect(find.byTooltip('Menu'), findsOneWidget);

    expect(store.value, isNull);
  });

  testWidgets('forgot password is available from the sign-in screen', (
    tester,
  ) async {
    final store = _Store();

    await tester.pumpWidget(MyApp(auth: store.model));
    await _tap(tester, 'Forgot password?');

    expect(find.text('Forgot password'), findsOneWidget);
    expect(find.text('Send reset email'), findsOneWidget);
    expect(find.text(AuthModel.questions.first), findsOneWidget);
    expect(find.text(AuthModel.questions.last), findsOneWidget);
  });

  testWidgets('home header fits on a phone-sized screen', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MyApp());
    await _tap(tester, 'Login as Guest');

    final searchRect = tester.getRect(find.byType(TextField));
    final jobListRect = tester.getRect(find.byKey(const Key('homeJobList')));
    expect(searchRect.right, lessThanOrEqualTo(393));
    expect(searchRect.bottom, lessThanOrEqualTo(jobListRect.top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a job schedules an interview on the calendar', (
    tester,
  ) async {
    final eventStore = CalendarEventStore();
    final profileStore = JobSeekerProfileStore();
    addTearDown(eventStore.dispose);
    addTearDown(profileStore.dispose);
    const job = Job(
      id: 1,
      jobTitle: 'Data Analyst',
      country: 'Canada',
      experienceLevel: 'mid',
      educationLevel: 'Bachelor',
      year: 2025,
      salary: 80000,
      aiRiskScore: 0.2,
      primarySkill: 'SQL',
      skillDemandScore: 80,
      jobOpenings: 100,
      jobSurvivalClass: 1,
      salaryBucket: 'high',
      aiRiskCategory: 'low',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          eventStore: eventStore,
          profileStore: profileStore,
          auth: const AuthModel(),
          onLogout: () async {},
          onToggleDarkMode: () {},
          loadJobs: () async => [job],
          loadSalaries: () async => const [],
          loadSkills: () async => const [],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('job-1')));
    await tester.pumpAndSettle();
    expect(find.text('Schedule interview'), findsOneWidget);

    final today = DateUtils.dateOnly(DateTime.now());
    await tester.tap(find.byKey(const Key('schedule-interview-save')));
    await tester.pumpAndSettle();

    expect(
      eventStore.eventsFor(today).single.description,
      'Interview: Data Analyst',
    );

    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();
    final todayCell = find.byKey(
      ValueKey('calendar-day-${today.year}-${today.month}-${today.day}'),
    );
    await tester.ensureVisible(todayCell);
    await tester.tap(todayCell);
    await tester.pumpAndSettle();
    expect(find.textContaining('Interview: Data Analyst'), findsOneWidget);
  });

  testWidgets('salary results can schedule an interview', (tester) async {
    final eventStore = CalendarEventStore();
    final profileStore = JobSeekerProfileStore();
    addTearDown(eventStore.dispose);
    addTearDown(profileStore.dispose);
    const salary = Salary(
      id: 1,
      company: 'Acme',
      jobTitle: 'Platform Engineer',
      city: 'Toronto',
      salaryMin: 90000,
      salaryMax: 110000,
      salaryIsEstimate: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          eventStore: eventStore,
          profileStore: profileStore,
          auth: const AuthModel(),
          onLogout: () async {},
          onToggleDarkMode: () {},
          loadJobs: () async => const [],
          loadSalaries: () async => const [salary],
          loadSkills: () async => const [],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scheduleButton = find.byTooltip(
      'Schedule interview for Platform Engineer',
    );
    expect(scheduleButton, findsOneWidget);
    await tester.tap(scheduleButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('schedule-interview-save')));
    await tester.pumpAndSettle();

    final today = DateUtils.dateOnly(DateTime.now());
    expect(
      eventStore.eventsFor(today).single.description,
      'Interview: Platform Engineer',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'create account, restart and sign in without security questions',
    (tester) async {
      final store = _Store();

      await tester.pumpWidget(MyApp(auth: store.model));

      await _tap(tester, 'Sign up');

      await _fill(tester, [
        'alex',
        'a@example.com',
        'example-pass',
        'Oak Grove',
        'Sparrow',
      ]);

      await _tap(tester, 'Sign up');

      expect(find.byTooltip('Menu'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());

      await tester.pumpWidget(MyApp(auth: store.model));

      await tester.pumpAndSettle();

      await _fill(tester, ['alex', 'example-pass']);

      await _tap(tester, 'Login');

      expect(find.text('This week'), findsOneWidget);
      expect(find.text('Security questions'), findsNothing);
      expect(find.byTooltip('Menu'), findsOneWidget);
    },
  );

  testWidgets('small screens can open and cancel account creation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.reset);

    final store = _Store();

    await store.register();

    await tester.pumpWidget(MyApp(auth: store.model));

    await _tap(tester, 'Sign up');
    expect(find.text('Create your account'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);

    expect(
      tester.widget<TextField>(find.byType(TextField).last).controller!.text,
      isEmpty,
    );
  });

  testWidgets('calendar expands a day and supports multiple events', (
    tester,
  ) async {
    final today = DateTime.now();

    await tester.pumpWidget(const MyApp());

    await _tap(tester, 'Login as Guest');

    await tester.pumpAndSettle();

    expect(find.byType(Scaffold), findsOneWidget);

    expect(find.byIcon(Icons.calendar_month), findsOneWidget);

    expect(find.text('This week'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);
    expect(find.text('${today.day}'), findsOneWidget);
    expect(find.text('Calendar'), findsNothing);

    final sectionRect = tester.getRect(find.byKey(const Key('homeSection')));
    final firstWeekDayRect = tester.getRect(
      find.byKey(
        ValueKey('home-day-${today.year}-${today.month}-${today.day}'),
      ),
    );

    expect(sectionRect.bottom - firstWeekDayRect.bottom, lessThanOrEqualTo(32));

    final calendarButtonRect = tester.getRect(find.byTooltip('Calendar'));

    final menuButtonRect = tester.getRect(find.byTooltip('Menu'));

    expect(calendarButtonRect.right, lessThanOrEqualTo(sectionRect.right));

    expect(calendarButtonRect.top, greaterThanOrEqualTo(sectionRect.top));

    expect(calendarButtonRect.top, lessThan(sectionRect.top + 64));

    expect(menuButtonRect.top, lessThan(sectionRect.top));

    await tester.tap(find.byTooltip('Calendar'));

    await tester.pumpAndSettle();

    expect(find.text('Calendar'), findsOneWidget);

    expect(find.textContaining('${today.year}'), findsOneWidget);

    final todayCell = find.byKey(
      ValueKey('calendar-day-${today.year}-${today.month}-${today.day}'),
    );

    await tester.scrollUntilVisible(
      todayCell,
      150,
      scrollable: find.descendant(
        of: find.byType(GridView),
        matching: find.byType(Scrollable),
      ),
    );

    await tester.ensureVisible(todayCell);
    await tester.tap(todayCell);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('expandedDay')), findsOneWidget);

    await tester.tap(find.text('Add event'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Interview');

    await tester.pump();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.textContaining(': Interview'), findsOneWidget);

    await tester.tap(find.text('Add event'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Follow-up call');

    await tester.pump();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('expandedDay')),
        matching: find.byType(ListTile),
      ),
      findsNWidgets(2),
    );

    expect(find.textContaining(': Follow-up call'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    final homeToday = find.byKey(
      ValueKey('home-day-${today.year}-${today.month}-${today.day}'),
    );

    await tester.tap(homeToday);
    await tester.pumpAndSettle();

    expect(
      find.byKey(
        Key('expanded-home-day-${today.year}-${today.month}-${today.day}'),
      ),
      findsOneWidget,
    );

    expect(find.textContaining(': Interview'), findsOneWidget);

    expect(find.textContaining(': Follow-up call'), findsOneWidget);

    expect(find.text('Add event'), findsNothing);

    expect(find.byTooltip('Remove event'), findsNothing);
  });

  testWidgets('job-seeker profile can be created and reopened', (tester) async {
    await tester.pumpWidget(const MyApp());

    await _tap(tester, 'Login as Guest');
    await tester.pumpAndSettle();

    await _openProfile(tester);

    expect(find.text('Build your job-seeker profile'), findsOneWidget);

    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Alex Chen');

    await tester.enterText(find.byType(TextFormField).at(2), 'Data Analyst');

    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Save profile'),
      180,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );

    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(find.text('Alex Chen'), findsOneWidget);
    expect(find.text('Data Analyst'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await _openProfile(tester);

    expect(find.text('Alex Chen'), findsOneWidget);
    expect(find.text('Data Analyst'), findsOneWidget);
  });

  testWidgets('profile dark mode button switches the app theme', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await _tap(tester, 'Login as Guest');
    await _openProfile(tester);

    expect(find.byTooltip('Switch to dark mode'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byTooltip('Switch to dark mode')))
          .brightness,
      Brightness.light,
    );

    await tester.tap(find.byTooltip('Switch to dark mode'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Switch to light mode'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byTooltip('Switch to light mode')))
          .brightness,
      Brightness.dark,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Job Crunchers'))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('logout asks first, returns to login and clears session data', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await _tap(tester, 'Login as Guest');
    await tester.pumpAndSettle();

    // Save a profile so we can check it is cleared on logout.
    await _openProfile(tester);

    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Alex Chen');
    await tester.enterText(find.byType(TextFormField).at(2), 'Data Analyst');
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Save profile'),
      180,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Cancel keeps the user signed in.
    await _openLogout(tester);
    await tester.pumpAndSettle();

    expect(find.text('Log out?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Menu'), findsOneWidget);

    // Confirming returns to the login screen.
    await _openLogout(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byTooltip('Menu'), findsNothing);

    // The next session starts with an empty profile.
    await _tap(tester, 'Login as Guest');
    await tester.pumpAndSettle();

    await _openProfile(tester);

    expect(find.text('Build your job-seeker profile'), findsOneWidget);
  });

  testWidgets('profile offers security-question password changes', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await _tap(tester, 'Login as Guest');
    await _openProfile(tester);

    await tester.tap(find.byTooltip('Change password'));
    await tester.pumpAndSettle();

    expect(find.text('Current password'), findsOneWidget);
    expect(find.text('New password'), findsOneWidget);
    expect(find.text(AuthModel.questions.first), findsOneWidget);
    expect(find.text(AuthModel.questions.last), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Change password'), findsNothing);
  });
}
