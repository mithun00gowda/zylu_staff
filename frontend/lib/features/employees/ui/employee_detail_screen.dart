import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../data/employee.dart';
import 'employee_actions.dart';
import 'employee_card.dart';

/// FR-11 + FR-18: employee profile with edit / (de)activate / delete.
class EmployeeDetailScreen extends StatefulWidget {
  const EmployeeDetailScreen({super.key, required this.employee});

  final Employee employee;

  @override
  State<EmployeeDetailScreen> createState() => _EmployeeDetailScreenState();
}

class _EmployeeDetailScreenState extends State<EmployeeDetailScreen> {
  late Employee _e = widget.employee;

  Future<void> _edit() async {
    final updated = await openEmployeeForm(context, employee: _e);
    if (updated != null) setState(() => _e = updated);
  }

  Future<void> _toggle() async {
    final updated = await toggleEmployeeActive(context, _e);
    if (updated != null) setState(() => _e = updated);
  }

  Future<void> _delete() async {
    if (await deleteEmployee(context, _e) && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final e = _e;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Employee profile'),
        actions: [
          TextButton.icon(
            key: const Key('detail-edit'),
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit'),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => v == 'toggle' ? _toggle() : _delete(),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'toggle', child: Text(e.isActive ? 'Deactivate' : 'Reactivate')),
              PopupMenuItem(
                value: 'delete',
                child: Text('Delete', style: TextStyle(color: theme.colorScheme.error)),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: e.isHighlighted ? AppColors.highlightBackground : AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: e.isHighlighted ? AppColors.highlightBorder : AppColors.border),
                ),
                child: Column(
                  children: [
                    EmployeeAvatar(initials: e.initials, highlighted: e.isHighlighted, active: e.isActive, radius: 36),
                    const SizedBox(height: 12),
                    Text(e.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      '${e.designation}${e.branch != null ? ' · ${e.branch}' : ''}',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 10),
                    if (e.isHighlighted) const HighlightBadge() else StatusPill(isActive: e.isActive),
                    if (e.isHighlighted) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Active and with the team for more than 5 years',
                        style: theme.textTheme.bodySmall?.copyWith(color: AppColors.highlightText),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    _row(Icons.badge_outlined, 'Employee code', e.employeeCode),
                    _row(Icons.store_outlined, 'Branch', e.branch ?? '—'),
                    _row(Icons.event_outlined, 'Joined', DateFormat('d MMMM yyyy').format(e.joiningDate)),
                    _row(Icons.timelapse, 'Years of service', '${e.yearsOfService}'),
                    _row(Icons.toggle_on_outlined, 'Status', e.isActive ? 'Active' : 'Inactive'),
                    _row(Icons.email_outlined, 'Email', e.email),
                    _row(Icons.phone_outlined, 'Phone', e.phone ?? '—'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Label above value, so the value gets the full row width: long emails stay on one
  /// line instead of breaking mid-word. (A ListTile trailing also crashed layout on long values.)
  Widget _row(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    ),
  );
}
