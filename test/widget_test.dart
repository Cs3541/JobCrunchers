import 'package:flutter_test/flutter_test.dart';

import 'package:job_crunchers/main.dart';

void main() {
  testWidgets('JobCrunchers smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('JobCrunchers'), findsOneWidget);
    expect(find.text('Find work for the future'), findsOneWidget);
    expect(find.text('Search job title or skill'), findsOneWidget);
  });
}
