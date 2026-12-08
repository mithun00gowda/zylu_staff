import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylu_staff/core/theme.dart';

import 'fake_api.dart';
import 'fixtures.dart';

List<Map<String, dynamic>> seed() => [
  employeeJson(id: 1, name: 'Ananya Rao', highlighted: true, years: 8),
  employeeJson(id: 2, name: 'Arjun Reddy', highlighted: false, years: 5), // exactly 5y → not green
  employeeJson(id: 3, name: 'Suresh Gowda', active: false, highlighted: false, years: 10),
];

Future<void> setSize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<FakeApi> pumpApp(WidgetTester tester, {Size size = const Size(1440, 1000), FakeApi? api}) async {
  await setSize(tester, size);
  final fake = api ?? FakeApi(seed());
  await tester.pumpWidget(fake.app());
  await tester.pumpAndSettle();
  return fake;
}

Future<void> openEmployees(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('nav-employees')));
  await tester.pumpAndSettle();
}

Color? rowColor(WidgetTester tester, int id) => tester.widget<Material>(find.byKey(ValueKey('employee-row-$id'))).color;

void main() {
  testWidgets('FR-15: dashboard shows KPIs, charts and milestones', (tester) async {
    await pumpApp(tester);

    expect(find.text('Zylu Staff'), findsOneWidget); // sidebar (wide layout)
    expect(find.text('Long-serving (5+ yrs)'), findsWidgets);
    expect(find.text('4.0 yrs'), findsOneWidget); // avg tenure parsed from an int
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
    expect(find.text('Upcoming 5-year milestones'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('FR-7/FR-17: only the highlighted row in the table is green', (tester) async {
    await pumpApp(tester);
    await openEmployees(tester);

    expect(find.text('EMPLOYEE'), findsOneWidget); // table header
    expect(rowColor(tester, 1), AppColors.highlightBackground);
    expect(rowColor(tester, 2), AppColors.surface);
    expect(rowColor(tester, 3), AppColors.surface);
    expect(find.byKey(const Key('highlight-badge')), findsOneWidget);
  });

  testWidgets('FR-9: the 5+ yrs chip filters on the server', (tester) async {
    final api = await pumpApp(tester);
    await openEmployees(tester);
    await tester.tap(find.byKey(const Key('filter-highlighted')));
    await tester.pumpAndSettle();

    expect(api.called('GET', '/api/employees').last.url.queryParameters['highlighted'], '1');
    expect(find.text('Arjun Reddy'), findsNothing);
    expect(find.text('Showing 1 of 3'), findsOneWidget);
  });

  testWidgets('FR-10: error state with Retry recovers', (tester) async {
    final api = FakeApi(seed())..offline = true;
    await pumpApp(tester, api: api);
    expect(find.text('Could not load the dashboard'), findsOneWidget);

    await openEmployees(tester);
    expect(find.text('Could not load employees'), findsOneWidget);

    api.offline = false;
    await tester.tap(find.byKey(const Key('retry-button')));
    await tester.pumpAndSettle();
    expect(find.text('Ananya Rao'), findsOneWidget);
  });

  testWidgets('FR-18: add employee posts the form and refreshes list + dashboard', (tester) async {
    final api = await pumpApp(tester);
    final dashboardCallsBefore = api.called('GET', '/api/dashboard').length;

    await tester.tap(find.byKey(const Key('add-employee-button')));
    await tester.pumpAndSettle();

    // Client-side validation first.
    await tester.tap(find.byKey(const Key('save-employee')));
    await tester.pumpAndSettle();
    expect(find.text('Name is required'), findsOneWidget);
    expect(api.called('POST', '/api/employees'), isEmpty);

    await tester.enterText(find.byKey(const Key('field-name')), 'Kiran Rao');
    await tester.pumpAndSettle();
    expect(find.text('Name is required'), findsNothing); // error clears as soon as the field is fixed
    await tester.enterText(find.byKey(const Key('field-code')), 'ZY-0100');
    await tester.enterText(find.byKey(const Key('field-email')), 'kiran@example.com');
    await tester.tap(find.byKey(const Key('field-designation')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Receptionist').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('field-joining-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('save-employee')));
    await tester.pumpAndSettle();

    final post = api.called('POST', '/api/employees').single;
    expect(post.body, contains('"designation":"Receptionist"'));
    expect(post.body, contains('"is_active":true'));
    expect(find.text('Kiran Rao added'), findsOneWidget); // snackbar
    expect(find.text('Kiran Rao'), findsWidgets); // shell switched to the Employees table
    expect(api.called('GET', '/api/dashboard').length, greaterThan(dashboardCallsBefore));
  });

  testWidgets('FR-18: server 422 errors appear under the field', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('add-employee-button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('field-name')), 'Dup');
    await tester.enterText(find.byKey(const Key('field-code')), 'ZY-0200');
    await tester.enterText(find.byKey(const Key('field-email')), 'ananya.rao@example.com'); // already taken
    await tester.tap(find.byKey(const Key('field-designation')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Senior Stylist').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('field-joining-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-employee')));
    await tester.pumpAndSettle();

    expect(find.text('The email has already been taken.'), findsOneWidget);
    expect(find.byKey(const Key('save-employee')), findsOneWidget); // dialog still open
  });

  testWidgets('FR-18: deactivate (with confirm) removes the highlight; delete removes the row', (tester) async {
    final api = await pumpApp(tester);
    await openEmployees(tester);

    await tester.tap(find.byKey(const ValueKey('row-menu-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deactivate'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-button')));
    await tester.pumpAndSettle();

    expect(api.called('PUT', '/api/employees/1').single.body, '{"is_active":false}');
    expect(rowColor(tester, 1), AppColors.surface);

    await tester.tap(find.byKey(const ValueKey('row-menu-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-button')));
    await tester.pumpAndSettle();

    expect(api.called('DELETE', '/api/employees/2'), hasLength(1));
    expect(find.byKey(const ValueKey('employee-row-2')), findsNothing);
  });

  testWidgets('phone layout: bottom nav, cards, no overflow on dashboard or employees', (tester) async {
    await pumpApp(tester, size: const Size(375, 812));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Zylu Staff'), findsNothing); // no sidebar
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Employees').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('employee-card-1')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('employee-card-1')));
    await tester.pumpAndSettle();
    expect(find.text('Active and with the team for more than 5 years'), findsOneWidget);
  });

  testWidgets('tablet layout (800px) renders dashboard rows without errors', (tester) async {
    await pumpApp(tester, size: const Size(800, 1200));
    expect(tester.takeException(), isNull);
    expect(find.text('Headcount by branch'), findsOneWidget);
  });
}
