import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_api.dart';
import 'fixtures.dart';

/// Every screen × device size × text scale, collecting ALL layout errors
/// (not just the first). Complements the on-simulator walkthrough, and covers
/// landscape + accessibility text sizes that simulators can't switch to from the CLI.
const sizes = <String, Size>{
  'iPhone SE': Size(375, 667),
  'iPhone 16 Pro': Size(402, 874),
  'iPhone 16 Pro Max': Size(440, 956),
  'iPhone landscape': Size(874, 402),
  'iPad portrait': Size(820, 1180),
  'iPad landscape': Size(1180, 820),
  'Desktop': Size(1440, 900),
};
const textScales = [1.0, 1.3, 1.6];

List<Map<String, dynamic>> manyEmployees() => [
      employeeJson(id: 1, name: 'Ananya Rao', highlighted: true, years: 8),
      employeeJson(id: 2, name: 'Arjun Reddy', highlighted: false, years: 5),
      employeeJson(id: 3, name: 'Suresh Gowda', active: false, highlighted: false, years: 10),
      // Long names / values to stress truncation
      employeeJson(id: 4, name: 'Venkatanarasimharajuvaripeta Subramaniam', highlighted: true, years: 12),
      for (var i = 5; i < 25; i++) employeeJson(id: i, name: 'Staff Member $i', highlighted: i.isEven, years: i % 11),
    ];

void main() {
  for (final MapEntry(key: name, value: size) in sizes.entries) {
    for (final scale in textScales) {
      testWidgets('$name @ text ${scale}x: no layout errors on any screen', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final errors = <String>{};
        var screen = 'dashboard';
        final original = FlutterError.onError;
        FlutterError.onError = (d) {
          final where = d.toString().split('\n').where((l) => l.contains('lib/')).take(1).join();
          errors.add('[$screen] ${d.exceptionAsString().split('\n').first} ${where.trim()}');
          debugPrint('LAYOUT-ERROR-FULL [$screen] ${d.toString().split('\n').take(12).join(' / ')}');
        };

        try {
          final api = FakeApi(manyEmployees());
          await tester.pumpWidget(api.app());
          await tester.pumpAndSettle();

          // Dashboard: scroll to the bottom so every card lays out.
          await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
          await tester.pumpAndSettle();

          // Employees
          screen = 'employees';
          final wide = find.byKey(const Key('nav-employees')).evaluate().isNotEmpty;
          await tester.tap(wide
              ? find.byKey(const Key('nav-employees'))
              : find.descendant(of: find.byType(NavigationBar), matching: find.text('Employees')));
          await tester.pumpAndSettle();

          screen = 'employees+filters';
          await tester.tap(find.byKey(const Key('branch-filter')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Indiranagar').last);
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('role-filter')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Senior Stylist').last);
          await tester.pumpAndSettle();

          screen = 'empty-state';
          await tester.enterText(find.byKey(const Key('search-field')), 'zzz');
          api.employees = []; // simulate "no results"
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
          api.employees = manyEmployees();
          await tester.enterText(find.byKey(const Key('search-field')), '');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();

          // Detail
          screen = 'detail';
          final longName = find.text('Venkatanarasimharajuvaripeta Subramaniam');
          final vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
          await tester.scrollUntilVisible(longName, 200, scrollable: vertical.last); // lists build lazily
          await tester.ensureVisible(longName.first); // built ≠ on screen: bring it fully into view
          await tester.pumpAndSettle();
          await tester.tap(longName.first);
          await tester.pumpAndSettle();
          screen = 'detail-edit-form';
          await tester.tap(find.byKey(const Key('detail-edit')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Back'));
          await tester.pumpAndSettle();

          // Add form + validation messages
          screen = 'add-form';
          final fab = find.byKey(const Key('add-employee-fab'));
          await tester.tap(fab.evaluate().isNotEmpty ? fab : find.byKey(const Key('add-employee-button')));
          await tester.pumpAndSettle();
          screen = 'add-form-validation';
          await tester.ensureVisible(find.byKey(const Key('save-employee')));
          await tester.tap(find.byKey(const Key('save-employee')));
          await tester.pumpAndSettle();

          screen = 'error-state';
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          api.offline = true;
          await tester.tap(find.byTooltip('Refresh').evaluate().isNotEmpty ? find.byTooltip('Refresh') : find.text('Refresh'));
          await tester.pumpAndSettle();
        } finally {
          FlutterError.onError = original;
          for (final e in errors) {
            debugPrint('LAYOUT-ERROR $name @${scale}x $e');
          }
        }

        expect(errors, isEmpty, reason: errors.join('\n'));
      });
    }
  }
}
