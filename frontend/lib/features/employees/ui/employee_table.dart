import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../data/employee.dart';
import 'employee_actions.dart';
import 'employee_card.dart' show HighlightBadge, StatusPill;

/// FR-17: data table for wide screens. Built from rows (not DataTable) so a
/// highlighted row can get the green left bar from FR-7.
class EmployeeTable extends StatelessWidget {
  const EmployeeTable({super.key, required this.employees});

  final List<Employee> employees;

  static const _flex = [32, 11, 17, 15, 16, 13];
  static const _actionsWidth = 48.0;

  @override
  Widget build(BuildContext context) {
    final header = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600, letterSpacing: 0.4);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: const Color(0xFFFAF9FD),
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
            child: Row(
              children: [
                for (final (i, label) in ['EMPLOYEE', 'CODE', 'ROLE', 'BRANCH', 'JOINED', 'STATUS'].indexed)
                  Expanded(
                    flex: _flex[i],
                    child: Text(label, style: header),
                  ),
                const SizedBox(width: _actionsWidth),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.separated(
              itemCount: employees.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, i) => _Row(employee: employees[i]),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.employee});

  final Employee employee;

  @override
  Widget build(BuildContext context) {
    final e = employee;
    final theme = Theme.of(context);
    final ink = e.isActive ? AppColors.textPrimary : AppColors.textSecondary;
    final cell = theme.textTheme.bodyMedium?.copyWith(color: ink);
    const flex = EmployeeTable._flex;

    return Material(
      key: ValueKey('employee-row-${e.id}'),
      color: e.isHighlighted ? AppColors.highlightBackground : AppColors.surface,
      child: InkWell(
        onTap: () => openEmployeeDetail(context, e),
        hoverColor: e.isHighlighted ? const Color(0xFFDCEFDD) : const Color(0xFFF7F6FB),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: e.isHighlighted ? AppColors.highlightBorder : Colors.transparent, width: 4),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(
            children: [
              Expanded(
                flex: flex[0],
                child: Row(
                  children: [
                    EmployeeAvatar(initials: e.initials, highlighted: e.isHighlighted, active: e.isActive, radius: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: cell?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            e.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: flex[1],
                child: Text(e.employeeCode, style: cell?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
              ),
              Expanded(
                flex: flex[2],
                child: Text(e.designation, style: cell, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              Expanded(
                flex: flex[3],
                child: Text(e.branch ?? '—', style: cell, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              Expanded(
                flex: flex[4],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(DateFormat('d MMM yyyy').format(e.joiningDate), style: cell),
                    Text(
                      yearsLabel(e.yearsOfService),
                      style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: flex[5],
                child: Align(
                  alignment: Alignment.centerLeft,
                  // scaleDown: at large text sizes the badge shrinks instead of overflowing the column.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: e.isHighlighted ? const HighlightBadge() : StatusPill(isActive: e.isActive),
                  ),
                ),
              ),
              SizedBox(
                width: EmployeeTable._actionsWidth,
                child: EmployeeRowMenu(employee: e),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ⋮ menu: view, edit, (de)activate, delete.
class EmployeeRowMenu extends StatelessWidget {
  const EmployeeRowMenu({super.key, required this.employee});

  final Employee employee;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      key: ValueKey('row-menu-${employee.id}'),
      tooltip: 'Actions',
      icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
      onSelected: (action) {
        switch (action) {
          case 'view':
            openEmployeeDetail(context, employee);
          case 'edit':
            openEmployeeForm(context, employee: employee);
          case 'toggle':
            toggleEmployeeActive(context, employee);
          case 'delete':
            deleteEmployee(context, employee);
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: 'view',
          child: ListTile(leading: Icon(Icons.visibility_outlined), title: Text('View details')),
        ),
        const PopupMenuItem(
          value: 'edit',
          child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Edit')),
        ),
        PopupMenuItem(
          value: 'toggle',
          child: ListTile(
            leading: Icon(employee.isActive ? Icons.person_off_outlined : Icons.person_outline),
            title: Text(employee.isActive ? 'Deactivate' : 'Reactivate'),
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: ListTile(
            leading: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
            title: Text('Delete', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ),
      ],
    );
  }
}
