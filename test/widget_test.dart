import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_crunchers/main.dart';
import 'package:job_crunchers/models/auth_model.dart';

class _Store {
  String? value;

  AuthModel get model => AuthModel(
    read: () async => value,
    write: (data) async {
      value = data;
    },
    hash: (text, salt) async =>
        base64Encode(utf8.encode('$salt:$text')),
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

Future<void> _fill(
  WidgetTester tester,
  List<String> entries,
) async {
  for (var i = 0; i < entries.length; i++) {
    final field = find.byType(TextField).at(i);

    await tester.ensureVisible(field);
    await tester.enterText(field, entries[i]);
    await tester.pump();
  }
}

void main() {
  test(
    'password and answers are stored as salted hashes',
    () async {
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

      for (final secret in [
        'unique-demo-pass',
        'red oak',
        'bunny',
      ]) {
        expect(data!.toLowerCase(), isNot(contains(secret)));
      }

      final challenge = await auth.login(
        'linda',
        'unique-demo-pass',
      );

      expect(
        await auth.verify(challenge, ['red oak', 'bunny']),
        'linda',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'duplicate emails, usernames and missing answers are rejected',
    () async {
      final store = _Store();

      final denied = throwsA(isA<AuthError>());

      await expectLater(
        store.register(answers: ['oak grove', ' ']),
        denied,
      );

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

  test(
    'password and both answers are required on subsequent logins',
    () async {
      final store = _Store();

      await store.register();

      final denied = throwsA(isA<AuthError>());

      await expectLater(
        store.model.login('alex', 'bad password'),
        denied,
      );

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
        await store.model.verify(
          challenge,
          ['  OAK    grove ', 'Sparrow'],
        ),
        'alex',
      );
    },
  );

  testWidgets(
    'guest can enter without creating an account',
    (tester) async {
      final store = _Store();

      await tester.pumpWidget(MyApp(auth: store.model));

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.byTooltip('Log out'), findsNothing);

      await _tap(tester, 'Login as Guest');

      expect(find.text('This week'), findsOneWidget);
      expect(find.byTooltip('Log out'), findsOneWidget);

      expect(store.value, isNull);
    },
  );

  testWidgets(
    'create account, restart and sign in with both answers',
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

      expect(find.byTooltip('Log out'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());

      await tester.pumpWidget(MyApp(auth: store.model));

      await tester.pumpAndSettle();

      await _fill(tester, ['alex', 'example-pass']);

      await _tap(tester, 'Login');

      expect(
        find.text('Security questions'),
        findsOneWidget,
      );

      expect(find.byTooltip('Log out'), findsNothing);

      await _fill(tester, ['Oak Grove', 'wrong']);

      await _tap(tester, 'Verify answers');

      expect(
        find.text('Check both answers and try again.'),
        findsOneWidget,
      );

      expect(find.byTooltip('Log out'), findsNothing);

      await _fill(tester, ['Oak Grove', 'Sparrow']);

      await _tap(tester, 'Verify answers');

      expect(find.byTooltip('Log out'), findsOneWidget);
    },
  );

  testWidgets(
    'small screens can scroll and cancel an in-progress login',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;

      addTearDown(tester.view.reset);

      final store = _Store();

      await store.register();

      await tester.pumpWidget(MyApp(auth: store.model));

      await _tap(tester, 'Sign up');
      await _tap(tester, 'Login');

      await _fill(tester, ['alex', 'example-pass']);

      await _tap(tester, 'Login');
      await _tap(tester, 'Back to login');

      expect(find.text('Welcome back'), findsOneWidget);

      expect(
        tester.widget<TextField>(
          find.byType(TextField).last,
        ).controller!.text,
        isEmpty,
      );
    },
  );

  testWidgets(
    'calendar expands a day and supports multiple events',
    (tester) async {
      final today = DateTime.now();

      await tester.pumpWidget(const MyApp());

      await _tap(tester, 'Login as Guest');

      await tester.pumpAndSettle();

      expect(find.byType(Scaffold), findsOneWidget);

      expect(
        find.byIcon(Icons.calendar_month),
        findsOneWidget,
      );

      expect(find.text('This week'), findsOneWidget);
      expect(find.text('Sun'), findsOneWidget);
      expect(find.text('${today.day}'), findsOneWidget);
      expect(find.text('Calendar'), findsNothing);

      final sectionRect = tester.getRect(
        find.byKey(const Key('homeSection')),
      );
      expect(sectionRect.height, lessThanOrEqualTo(144));

      final calendarButtonRect = tester.getRect(
        find.byTooltip('Calendar'),
      );

      final profileButtonRect = tester.getRect(
        find.byTooltip('Profile'),
      );

      expect(
        calendarButtonRect.right,
        lessThanOrEqualTo(sectionRect.right),
      );

      expect(
        calendarButtonRect.top,
        greaterThanOrEqualTo(sectionRect.top),
      );

      expect(
        calendarButtonRect.top,
        lessThan(sectionRect.top + 64),
      );

      expect(
        profileButtonRect.left,
        lessThan(calendarButtonRect.left),
      );

      expect(
        profileButtonRect.top,
        lessThan(sectionRect.top),
      );

      await tester.tap(find.byTooltip('Calendar'));

      await tester.pumpAndSettle();

      expect(find.text('Calendar'), findsOneWidget);

      expect(
        find.textContaining('${today.year}'),
        findsOneWidget,
      );

      final todayCell = find.byKey(
        ValueKey(
          'calendar-day-${today.year}-${today.month}-${today.day}',
        ),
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

      expect(
        find.byKey(const Key('expandedDay')),
        findsOneWidget,
      );

      await tester.tap(find.text('Add event'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'Interview',
      );

      await tester.pump();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(': Interview'),
        findsOneWidget,
      );

      await tester.tap(find.text('Add event'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'Follow-up call',
      );

      await tester.pump();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(ListTile), findsNWidgets(2));

      expect(
        find.textContaining(': Follow-up call'),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();

      final homeToday = find.byKey(
        ValueKey(
          'home-day-${today.year}-${today.month}-${today.day}',
        ),
      );

      await tester.tap(homeToday);
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          Key(
            'expanded-home-day-${today.year}-${today.month}-${today.day}',
          ),
        ),
        findsOneWidget,
      );

      expect(
        find.textContaining(': Interview'),
        findsOneWidget,
      );

      expect(
        find.textContaining(': Follow-up call'),
        findsOneWidget,
      );

      expect(find.text('Add event'), findsNothing);

      expect(
        find.byTooltip('Remove event'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'profile button toggles the app theme',
    (tester) async {
      await tester.pumpWidget(const MyApp());

      await _tap(tester, 'Login as Guest');
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Dark mode'), findsOneWidget);
      await tester.tap(find.byTooltip('Dark mode'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Light mode'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byTooltip('Light mode'))).brightness,
        Brightness.dark,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(
        Theme.of(tester.element(find.byTooltip('Profile'))).brightness,
        Brightness.dark,
      );
    },
  );

  testWidgets(
    'job-seeker profile can be created and reopened',
    (tester) async {
      await tester.pumpWidget(const MyApp());

      await _tap(tester, 'Login as Guest');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();

      expect(
        find.text('Build your job-seeker profile'),
        findsOneWidget,
      );

      await tester.tap(find.text('Create profile'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Alex Chen',
      );

      await tester.enterText(
        find.byType(TextFormField).at(2),
        'Data Analyst',
      );

      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Save profile'),
        180,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );

      await tester.ensureVisible(find.text('Save profile'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();

      expect(find.text('Alex Chen'), findsOneWidget);
      expect(find.text('Data Analyst'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Alex Chen'), findsOneWidget);
      expect(find.text('Data Analyst'), findsOneWidget);
    },
  );

  testWidgets(
    'logout asks first, returns to login and clears session data',
    (tester) async {
      await tester.pumpWidget(const MyApp());

      await _tap(tester, 'Login as Guest');
      await tester.pumpAndSettle();

      // Save a profile so we can check it is cleared on logout.
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create profile'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'Alex Chen');
      await tester.enterText(find.byType(TextFormField).at(2), 'Data Analyst');
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Save profile'),
        180,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.ensureVisible(find.text('Save profile'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Cancel keeps the user signed in.
      await tester.tap(find.byTooltip('Log out'));
      await tester.pumpAndSettle();

      expect(find.text('Log out?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Log out'), findsOneWidget);

      // Confirming returns to the login screen.
      await tester.tap(find.byTooltip('Log out'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.byTooltip('Log out'), findsNothing);

      // The next session starts with an empty profile.
      await _tap(tester, 'Login as Guest');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Build your job-seeker profile'), findsOneWidget);
    },
  );
}