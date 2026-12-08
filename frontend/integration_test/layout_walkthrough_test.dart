import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zylu_staff/features/employees/ui/employee_card.dart';
import 'package:zylu_staff/main.dart' as app;

/// Real app + real API, on a simulator/device. Visits every screen, menu, dialog and
/// state, collecting any layout error (e.g. RenderFlex overflow) with the step it
/// happened in, and takes a screenshot of each step.
///
/// Run:  flutter drive --driver=test_driver/integration_test.dart \
///         --target=integration_test/layout_walkthrough_test.dart -d DEVICE_ID --dart-define=DEVICE=se
const device = String.fromEnvironment('DEVICE', defaultValue: 'device');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('layout walkthrough: every screen, no overflow', (tester) async {
    final errors = <String>[];
    var step = 'startup';
    var shotNo = 0;

    EditableText.debugDeterministicCursor = true; // no cursor-blink frames
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = details.toString();
      final where = text.split('\n').where((l) => l.contains('lib/')).take(2).join(' | ');
      errors.add('[$step] ${details.exceptionAsString().split('\n').first} $where');
    };

    // Bounded waiting: never use open-ended pumpAndSettle on a real device. A blinking
    // cursor or progress spinner schedules frames forever and it would hang.
    Future<void> settle([int seconds = 1]) async {
      for (var i = 0; i < seconds * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> waitFor(Finder finder, {int seconds = 15}) async {
      for (var i = 0; i < seconds * 4; i++) {
        if (finder.evaluate().isNotEmpty) return;
        await tester.pump(const Duration(milliseconds: 250));
      }
      throw TestFailure('[$step] timed out waiting for $finder');
    }

    Future<void> shot(String name) async {
      step = name;
      await settle();
      shotNo++;
      await binding.takeScreenshot('$device-${shotNo.toString().padLeft(2, '0')}-$name');
    }

    Future<void> scrollDown(Finder scrollable, int times, String name) async {
      for (var i = 1; i <= times; i++) {
        await tester.drag(scrollable, const Offset(0, -450));
        await settle();
        await shot('$name-scroll$i');
      }
    }

    // On phones the Employees filters scroll away with the list, so go back up before using them.
    Future<void> scrollToTop() async {
      final vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
      if (vertical.evaluate().isEmpty) return;
      for (var i = 0; i < 4; i++) {
        await tester.drag(vertical.last, const Offset(0, 900));
        await settle();
      }
    }

    // Type into search, then dismiss the keyboard like a user would (on short phones it hides the results).
    Future<void> search(String text) async {
      final field = find.byKey(const Key('search-field'));
      await tester.ensureVisible(field);
      await tester.tap(field); // give it real focus first (it was unfocused by the previous search)
      await settle();
      await tester.enterText(field, text);
      await settle(2);
      FocusManager.instance.primaryFocus?.unfocus();
      await settle();
      final shown = find.textContaining('Showing').evaluate().map((e) => (e.widget as Text).data).join();
      debugPrint('SEARCH "$text" -> field="${tester.widget<EditableText>(find.descendant(of: field, matching: find.byType(EditableText))).controller.text}" $shown');
    }

    bool isWide() => find.byKey(const Key('nav-employees')).evaluate().isNotEmpty;

    Future<void> goTo(String label) async {
      if (isWide()) {
        await tester.tap(find.byKey(Key('nav-${label.toLowerCase()}')));
      } else {
        await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
      }
      await settle();
    }

    Future<void> back() async {
      await tester.tap(find.byTooltip('Back'));
      await settle();
    }

    Future<void> tapAdd() async {
      final fab = find.byKey(const Key('add-employee-fab'));
      await tester.tap(fab.evaluate().isNotEmpty ? fab : find.byKey(const Key('add-employee-button')));
      await settle();
    }

    try {
      // ---------- Dashboard ----------
      app.main();
      await waitFor(find.text('Total staff')); // top of the dashboard: lower cards aren't built yet on short screens
      await settle(2);
      await shot('dashboard');
      await scrollDown(find.byType(ListView).first, 4, 'dashboard');

      await tester.tap(
        find.byTooltip('Refresh').evaluate().isNotEmpty ? find.byTooltip('Refresh') : find.text('Refresh'),
      );
      await settle(2);

      // ---------- Employees list ----------
      await goTo('Employees');
      await waitFor(find.textContaining('Showing'));
      await shot('employees');
      final listFinder = find.byType(Scrollable).last;
      await scrollDown(listFinder, 2, 'employees');
      await scrollToTop();

      // Search, including the empty state
      await search('stylist');
      await shot('search-stylist');
      await search('zzzz');
      await waitFor(find.textContaining('Showing 0 of')); // header line is always on screen; the empty view may be below the fold
      await shot('search-empty-state');
      await search('');

      // Status chips
      for (final f in ['highlighted', 'inactive', 'active', 'all']) {
        await tester.tap(find.byKey(Key('filter-$f')));
        await settle(2);
        if (f != 'all') await shot('chip-$f');
      }

      // Branch / role / sort menus
      await tester.tap(find.byKey(const Key('branch-filter')));
      await settle();
      await shot('branch-menu');
      await tester.tap(find.text('Indiranagar').last);
      await settle(2);
      await tester.tap(find.byKey(const Key('role-filter')));
      await settle();
      await shot('role-menu');
      await tester.tap(find.text('Senior Stylist').last);
      await settle(2);
      await tester.tap(find.byKey(const Key('sort-menu')));
      await settle();
      await shot('sort-menu');
      await tester.tap(find.text('Newest first').last);
      await settle(2);
      await shot('filters-applied');
      await tester.tap(find.text('Clear filters'));
      await settle(2);
      await tester.tap(find.byKey(const Key('sort-menu')));
      await settle();
      await tester.tap(find.text('Name A–Z').last);
      await settle(2);

      // ---------- Detail ----------
      final firstItem = find.byType(EmployeeCard).evaluate().isNotEmpty
          ? find.byType(EmployeeCard).first
          : find
                .byWidgetPredicate(
                  (w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith('employee-row-'),
                )
                .first;
      await tester.tap(firstItem);
      await settle();
      await shot('detail');
      await tester.tap(find.byType(PopupMenuButton<String>).last);
      await settle();
      await shot('detail-menu');
      await tester.tap(find.text('Deactivate').last);
      await settle();
      await shot('confirm-deactivate');
      await tester.tap(find.text('Cancel'));
      await settle();

      await tester.tap(find.byKey(const Key('detail-edit')));
      await settle();
      await shot('edit-form');
      await tester.tap(find.text('Cancel'));
      await settle();
      await back();

      // ---------- Add employee (validation, pickers, save) ----------
      await tapAdd();
      await shot('add-form');
      await tester.tap(find.byKey(const Key('save-employee')));
      await settle();
      await shot('add-form-validation');

      final stamp = DateTime.now().millisecondsSinceEpoch % 100000;
      await tester.enterText(find.byKey(const Key('field-name')), 'Layout Tester');
      await tester.enterText(find.byKey(const Key('field-code')), 'IT-$stamp');
      await tester.enterText(find.byKey(const Key('field-email')), 'layout.$stamp@example.com');
      await tester.enterText(find.byKey(const Key('field-phone')), '+91 9000000000');
      FocusManager.instance.primaryFocus?.unfocus();
      await settle();
      await tester.ensureVisible(find.byKey(const Key('field-designation')));
      await tester.tap(find.byKey(const Key('field-designation')));
      await settle();
      await shot('role-dropdown');
      await tester.tap(find.text('Receptionist').last);
      await settle();
      await tester.ensureVisible(find.byKey(const Key('field-branch')));
      await tester.tap(find.byKey(const Key('field-branch')));
      await settle();
      await tester.tap(find.text('HSR Layout').last);
      await settle();
      await tester.ensureVisible(find.byKey(const Key('field-joining-date')));
      await tester.tap(find.byKey(const Key('field-joining-date')));
      await settle();
      await shot('date-picker');
      await tester.tap(find.text('OK'));
      await settle();
      await shot('add-form-filled');
      await tester.ensureVisible(find.byKey(const Key('save-employee')));
      await tester.tap(find.byKey(const Key('save-employee')));
      await waitFor(find.text('Layout Tester added'));
      await settle();
      await shot('after-add');

      // ---------- Clean up: find the new employee and delete it ----------
      await scrollToTop();
      await search('Layout Tester');
      // Scope to the card: find.text also matches the search field that contains the same text.
      final created = find.descendant(of: find.byType(EmployeeCard), matching: find.text('Layout Tester'));
      await waitFor(created);
      FocusManager.instance.primaryFocus?.unfocus(); // keyboard covers the lower half of short phones
      await settle();
      await tester.ensureVisible(created.first);
      await settle();
      await tester.tap(created.first);
      await settle();
      await tester.tap(find.byType(PopupMenuButton<String>).last);
      await settle();
      await tester.tap(find.text('Delete').last);
      await settle();
      await shot('confirm-delete');
      await tester.tap(find.byKey(const Key('confirm-button')));
      await settle(2);
      await search('');

      await goTo('Dashboard');
      await shot('dashboard-after-changes');
    } finally {
      // Report layout errors even if a later step failed, so a failure can't hide them.
      for (final e in errors.toSet()) {
        debugPrint('LAYOUT-ERROR $e');
      }
      debugPrint('LAYOUT-ERRORS-TOTAL ${errors.toSet().length}');
      FlutterError.onError = originalOnError;
      EditableText.debugDeterministicCursor = false;
    }
    expect(errors, isEmpty, reason: 'Layout errors found:\n${errors.toSet().join('\n')}');
  });
}
