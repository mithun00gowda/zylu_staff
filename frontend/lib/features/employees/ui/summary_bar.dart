import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../data/employee.dart';
import '../data/employee_repository.dart';

/// FR-8 + FR-9: the counts double as filter chips, so the user sees totals and filters in one row.
class SummaryBar extends StatelessWidget {
  const SummaryBar({super.key, required this.meta, required this.selected, required this.onSelected});

  final EmployeeMeta? meta;
  final EmployeeFilter selected;
  final ValueChanged<EmployeeFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final m = meta;
    final items = <(EmployeeFilter, String, int?)>[
      (EmployeeFilter.all, 'All', m?.total),
      (EmployeeFilter.active, 'Active', m?.active),
      (EmployeeFilter.inactive, 'Inactive', m?.inactive),
      (EmployeeFilter.highlighted, '5+ yrs', m?.highlighted),
    ];

    // Wrap (not a horizontal scroller) so every chip, especially "5+ yrs", is always
    // visible: on a narrow phone the chips flow onto a second line instead of being cut off.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (filter, label, count) in items)
            FilterChip(
              key: Key('filter-${filter.name}'),
              selected: selected == filter,
              showCheckmark: false,
              onSelected: (_) => onSelected(filter),
              selectedColor: filter == EmployeeFilter.highlighted ? AppColors.highlightBackground : null,
              side: filter == EmployeeFilter.highlighted && selected == filter
                  ? const BorderSide(color: AppColors.highlightBorder)
                  : null,
              label: Text(count == null ? label : '$label  $count'),
            ),
        ],
      ),
    );
  }
}

/// Explains what the green highlight means (FR-7).
class HighlightLegend extends StatelessWidget {
  const HighlightLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: AppColors.highlightBackground,
              border: Border.all(color: AppColors.highlightBorder, width: 2),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(child: Text('Green = active and with us for more than 5 years', style: style)),
        ],
      ),
    );
  }
}
