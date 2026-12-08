import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:job_crunchers/main.dart';

void main() {
  testWidgets(
    'calendar expands a day and supports multiple events',
    (tester) async {
      final today = DateTime.now();
      await tester.pumpWidget(const MyApp());

      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byIcon(Icons.calendar_month), findsOneWidget);
      expect(find.text('This week'), findsOneWidget);
      expect(find.text('Sun'), findsOneWidget);
      expect(find.text('${today.day}'), findsOneWidget);
      expect(find.text('Calendar'), findsNothing);

      final sectionRect = tester.getRect(find.byKey(const Key('homeSection')));
      final calendarButtonRect = tester.getRect(find.byTooltip('Calendar'));
      expect(calendarButtonRect.right, lessThanOrEqualTo(sectionRect.right));
      expect(calendarButtonRect.top, greaterThanOrEqualTo(sectionRect.top));
      expect(calendarButtonRect.top, lessThan(sectionRect.top + 64));

      await tester.tap(find.byTooltip('Calendar'));
      await tester.pumpAndSettle();

      expect(find.text('Calendar'), findsOneWidget);
      expect(find.textContaining('${today.year}'), findsOneWidget);

      final todayCell = find.byKey(
        ValueKey('calendar-day-${today.year}-${today.month}-${today.day}'),
      );
      await tester.ensureVisible(todayCell);
      await tester.tap(todayCell);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('expandedDay')), findsOneWidget);

      await tester.tap(find.text('Add event'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Interview');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.textContaining(': Interview'), findsOneWidget);

      await tester.tap(find.text('Add event'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Follow-up call');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(ListTile), findsNWidgets(2));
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
    },
  );
}
