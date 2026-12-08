import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../data/employee.dart';

/// FR-6 / FR-7: one employee. Highlighted employees get a green background, a green left border and a "5+ yrs" badge.
class EmployeeCard extends StatelessWidget {
  const EmployeeCard({super.key, required this.employee, this.onTap});

  final Employee employee;
  final VoidCallback? onTap;

  static final _dateFormat = DateFormat('MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = employee;
    final muted = !e.isActive;
    final textColor = muted ? theme.colorScheme.onSurfaceVariant : theme.colorScheme.onSurface;

    return Semantics(
      label: e.isHighlighted ? 'Long-serving active employee' : null,
      child: Card(
        key: ValueKey('employee-card-${e.id}'),
        color: e.isHighlighted ? AppColors.highlightBackground : theme.colorScheme.surface,
        shape: e.isHighlighted
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.highlightBorder, width: 1),
              )
            : null,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: e.isHighlighted
                ? const BoxDecoration(
                    border: Border(left: BorderSide(color: AppColors.highlightBorder, width: 6)),
                  )
                : null,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EmployeeAvatar(initials: e.initials, highlighted: e.isHighlighted, active: e.isActive, radius: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              e.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: textColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (e.isHighlighted) const HighlightBadge() else StatusPill(isActive: e.isActive),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [e.designation, if (e.branch != null) e.branch].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(color: textColor),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${e.employeeCode} · Joined ${_dateFormat.format(e.joiningDate)} · ${yearsLabel(e.yearsOfService)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HighlightBadge extends StatelessWidget {
  const HighlightBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('highlight-badge'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: AppColors.highlightBorder, borderRadius: BorderRadius.circular(20)),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.workspace_premium, size: 14, color: Colors.white),
          SizedBox(width: 3),
          Text(
            '5+ yrs',
            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isActive ? scheme.primaryContainer.withValues(alpha: 0.5) : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActive ? 'Active' : 'Inactive',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isActive ? scheme.primary : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
