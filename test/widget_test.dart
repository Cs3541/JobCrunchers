import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  if (find.byType(JobBrowser).evaluate().isEmpty) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pump();
    await tester.pump();
  }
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

// Sample dataset for testing the job browser.
void _jobs(WidgetTester tester) {
  rootBundle.evict('lib/Future of Jobs AI Dataset.csv');

  final messenger = tester.binding.defaultBinaryMessenger;

  messenger.setMockMessageHandler('flutter/assets', (message) async {
    final key = utf8.decode(
      message!.buffer.asUint8List(
        message.offsetInBytes,
        message.lengthInBytes,
      ),
    );

    if (!key.endsWith('Dataset.csv')) {
      return tester.binding.defaultBinaryMessenger.delegate.send(
        'flutter/assets',
        message,
      );
    }

    return ByteData.sublistView(
      utf8.encode(
        'header\nDeveloper,USA,Junior,BS,2026,80000,0.25,Python,1,1,1,1,Low Risk\nTester,Canada,Senior,MS,2026,100000,0.75,Java,1,1,1,1,High Risk',
      ),
    );
  });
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
    'guest can browse without creating an account',
    (tester) async {
      _jobs(tester);

      final store = _Store();

      await tester.pumpWidget(MyApp(auth: store.model));

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.byType(JobBrowser), findsNothing);

      await _tap(tester, 'Login as Guest');

      expect(find.text('JobCrunchers'), findsOneWidget);

      expect(
        find.text('Find work for the future'),
        findsOneWidget,
      );

      expect(
        find.text('Search job title or skill'),
        findsOneWidget,
      );

      expect(store.value, isNull);
    },
  );

  testWidgets(
    'create account, restart and sign in with both answers',
    (tester) async {
      _jobs(tester);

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

      expect(find.byType(JobBrowser), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());

      await tester.pumpWidget(MyApp(auth: store.model));

      await tester.pumpAndSettle();

      await _fill(tester, ['alex', 'example-pass']);

      await _tap(tester, 'Login');

      expect(
        find.text('Security questions'),
        findsOneWidget,
      );

      expect(find.byType(JobBrowser), findsNothing);

      await _fill(tester, ['Oak Grove', 'wrong']);

      await _tap(tester, 'Verify answers');

      expect(
        find.text('Check both answers and try again.'),
        findsOneWidget,
      );

      expect(find.byType(JobBrowser), findsNothing);

      await _fill(tester, ['Oak Grove', 'Sparrow']);

      await _tap(tester, 'Verify answers');

      expect(find.byType(JobBrowser), findsOneWidget);

      expect(
        find.text('Find work for the future'),
        findsOneWidget,
      );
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

      _jobs(tester);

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
    'job filters and salary results survive opening the calendar',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 1120);

      addTearDown(tester.view.reset);

      _jobs(tester);

      await tester.pumpWidget(const MyApp());

      await _tap(tester, 'Login as Guest');

      await tester.pumpAndSettle();

      expect(find.text('2 roles'), findsWidgets);

      await tester.enterText(
        find.byType(TextField),
        'Python',
      );

      await tester.pumpAndSettle();

      expect(find.text('1 roles'), findsOneWidget);
      expect(find.text(r'$80.0K'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);

      await tester.tap(find.byTooltip('Calendar'));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Python'), findsWidgets);
      expect(find.text(r'$80.0K'), findsOneWidget);

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();

      expect(find.text(r'$90.0K'), findsOneWidget);

      await tester.tap(find.text('All countries').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Canada').last);
      await tester.pumpAndSettle();

      expect(find.text(r'$100.0K'), findsOneWidget);

      await tester.tap(find.text('All risk levels').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Low Risk').last);
      await tester.pumpAndSettle();

      expect(find.text('0 roles'), findsOneWidget);
    },
  );

  testWidgets(
    'compact and landscape sizes keep profile and calendar',
    (tester) async {
      tester.view.devicePixelRatio = 1;

      addTearDown(tester.view.reset);

      tester.view.physicalSize = const Size(320, 568);

      _jobs(tester);

      await tester.pumpWidget(const MyApp());

      await _tap(tester, 'Login as Guest');

      await tester.pumpAndSettle();

      expect(find.text('This week'), findsOneWidget);

      tester.view.physicalSize = const Size(568, 320);

      await tester.pumpAndSettle();

      expect(find.byTooltip('Calendar'), findsOneWidget);
      expect(find.byTooltip('Profile'), findsOneWidget);
      expect(find.byType(JobBrowser), findsOneWidget);
    },
  );

  testWidgets(
    'calendar expands a day and supports multiple events',
    (tester) async {
      final today = DateTime.now();

      _jobs(tester);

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
        lessThan(sectionRect.left),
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
    'job-seeker profile can be created and reopened',
    (tester) async {
      _jobs(tester);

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
}