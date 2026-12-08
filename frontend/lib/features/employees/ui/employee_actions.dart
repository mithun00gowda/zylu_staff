import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../data/employee.dart';
import '../state/employee_list_controller.dart';
import 'employee_detail_screen.dart';
import 'employee_form_dialog.dart';

/// Shared entry points for FR-18 actions, used by the table, cards, detail screen and shell.

Future<Employee?> openEmployeeForm(BuildContext context, {Employee? employee}) async {
  final saved = await showDialog<Employee>(
    context: context,
    barrierDismissible: false,
    builder: (_) => EmployeeFormDialog(employee: employee), // providers sit above MaterialApp
  );
  if (saved != null && context.mounted) {
    _toast(context, employee == null ? '${saved.name} added' : 'Changes to ${saved.name} saved');
  }
  return saved;
}

Future<void> openEmployeeDetail(BuildContext context, Employee employee) {
  return Navigator.of(context).push(MaterialPageRoute(builder: (_) => EmployeeDetailScreen(employee: employee)));
}

Future<Employee?> toggleEmployeeActive(BuildContext context, Employee employee) async {
  final controller = context.read<EmployeeListController>();
  final activate = !employee.isActive;
  if (!activate) {
    final ok = await _confirm(
      context,
      title: 'Deactivate ${employee.name}?',
      message: 'They will be marked inactive and lose the long-serving highlight. You can reactivate them any time.',
      confirmLabel: 'Deactivate',
    );
    if (!ok || !context.mounted) return null;
  }
  try {
    final updated = await controller.setActive(employee, activate);
    if (context.mounted) _toast(context, '${employee.name} ${activate ? 'reactivated' : 'deactivated'}');
    return updated;
  } on ApiException catch (e) {
    if (context.mounted) _toast(context, e.message, error: true);
    return null;
  }
}

/// Returns true when the employee was deleted.
Future<bool> deleteEmployee(BuildContext context, Employee employee) async {
  final controller = context.read<EmployeeListController>();
  final ok = await _confirm(
    context,
    title: 'Delete ${employee.name}?',
    message: 'This permanently removes ${employee.employeeCode} from the directory. This cannot be undone.',
    confirmLabel: 'Delete',
    destructive: true,
  );
  if (!ok || !context.mounted) return false;
  try {
    await controller.delete(employee);
    if (context.mounted) _toast(context, '${employee.name} deleted');
    return true;
  } on ApiException catch (e) {
    if (context.mounted) _toast(context, e.message, error: true);
    return false;
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          key: const Key('confirm-button'),
          style: destructive ? FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

void _toast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        width: MediaQuery.sizeOf(context).width >= 700 ? 420 : null,
        backgroundColor: error ? Theme.of(context).colorScheme.error : null,
      ),
    );
}
