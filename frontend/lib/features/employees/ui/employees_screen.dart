import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../data/employee_repository.dart';
import '../state/employee_list_controller.dart';
import 'employee_actions.dart';
import 'employee_card.dart';
import 'employee_table.dart';
import 'summary_bar.dart';

/// FR-6 to FR-10, FR-17: the staff directory. Table on wide screens, cards on phones.
class EmployeesScreen extends StatelessWidget {
  const EmployeesScreen({super.key});

  static const tableBreakpoint = 1000.0;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<EmployeeListController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= tableBreakpoint;
        final hPad = constraints.maxWidth >= 700 ? 28.0 : 16.0;
        final header = _Header(controller: c, wide: wide, hPad: hPad, maxWidth: constraints.maxWidth);

        if (wide) {
          // Table keeps a fixed header and scrolls its own rows.
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              Expanded(
                child: Padding(padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 24), child: _wideBody(c)),
              ),
            ],
          );
        }

        // Phones/tablets: ONE scroll view. The filters scroll away with the list, so a short
        // screen (landscape) or large accessibility text can never squeeze the list to
        // negative height. Cards take their natural height (no fixed extent).
        final columns = constraints.maxWidth >= 700 ? 2 : 1;
        return RefreshIndicator(
          onRefresh: c.refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: header),
              ..._narrowBody(context, c, hPad, columns),
            ],
          ),
        );
      },
    );
  }

  Widget _wideBody(EmployeeListController c) {
    switch (c.status) {
      case LoadStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case LoadStatus.error:
        return _ErrorView(controller: c);
      case LoadStatus.ready:
        if (c.employees.isEmpty) return SingleChildScrollView(child: _EmptyView(controller: c));
        return EmployeeTable(employees: c.employees);
    }
  }

  List<Widget> _narrowBody(BuildContext context, EmployeeListController c, double hPad, int columns) {
    switch (c.status) {
      case LoadStatus.loading:
        return const [SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))];
      case LoadStatus.error:
        return [SliverFillRemaining(hasScrollBody: false, child: _ErrorView(controller: c))];
      case LoadStatus.ready:
        if (c.employees.isEmpty) {
          return [SliverFillRemaining(hasScrollBody: false, child: _EmptyView(controller: c))];
        }
        Widget card(int i) {
          final e = c.employees[i];
          return EmployeeCard(employee: e, onTap: () => openEmployeeDetail(context, e));
        }

        final rows = (c.employees.length / columns).ceil();
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 96), // bottom room for the FAB
            sliver: SliverList.separated(
              itemCount: rows,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, r) {
                if (columns == 1) return card(r);
                // Two cards per row, equal height.
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: card(r * 2)),
                      const SizedBox(width: 10),
                      Expanded(child: r * 2 + 1 < c.employees.length ? card(r * 2 + 1) : const SizedBox()),
                    ],
                  ),
                );
              },
            ),
          ),
        ];
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller, required this.wide, required this.hPad, required this.maxWidth});

  final EmployeeListController controller;
  final bool wide;
  final double hPad;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final chipMax = maxWidth - hPad * 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 12),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: wide ? 320 : chipMax,
                child: TextField(
                  key: const Key('search-field'),
                  onChanged: c.setSearch,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    hintText: 'Search name, code or role',
                    prefixIcon: Icon(Icons.search, size: 20),
                  ),
                ),
              ),
              _MenuChip<String?>(
                key: const Key('branch-filter'),
                icon: Icons.store_outlined,
                label: c.branch ?? 'All branches',
                active: c.branch != null,
                maxWidth: chipMax,
                options: [(null, 'All branches'), for (final b in c.lookups.branches) (b, b)],
                onSelected: c.setBranch,
              ),
              _MenuChip<String?>(
                key: const Key('role-filter'),
                icon: Icons.work_outline,
                label: c.designation ?? 'All roles',
                active: c.designation != null,
                maxWidth: chipMax,
                options: [(null, 'All roles'), for (final d in c.lookups.designations) (d, d)],
                onSelected: c.setDesignation,
              ),
              _MenuChip<EmployeeSort>(
                key: const Key('sort-menu'),
                icon: Icons.swap_vert,
                label: c.sort.label,
                active: c.sort != EmployeeSort.name,
                maxWidth: chipMax,
                options: [for (final s in EmployeeSort.values) (s, s.label)],
                onSelected: c.setSort,
              ),
              if (c.branch != null || c.designation != null || c.filter != EmployeeFilter.all)
                TextButton.icon(
                  onPressed: c.clearFilters,
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Clear filters'),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad - 16),
          child: SummaryBar(meta: c.meta, selected: c.filter, onSelected: c.setFilter),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad - 16),
          child: Row(
            children: [
              const Expanded(flex: 3, child: HighlightLegend()),
              if (c.status == LoadStatus.ready)
                Flexible(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Text(
                      'Showing ${c.employees.length} of ${c.meta?.total ?? 0}',
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.controller});

  final EmployeeListController controller;

  @override
  Widget build(BuildContext context) => MessageView(
    icon: Icons.cloud_off,
    title: 'Could not load employees',
    message: controller.errorMessage ?? '',
    action: FilledButton.icon(
      key: const Key('retry-button'),
      onPressed: controller.load,
      icon: const Icon(Icons.refresh),
      label: const Text('Retry'),
    ),
  );
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.controller});

  final EmployeeListController controller;

  @override
  Widget build(BuildContext context) => MessageView(
    icon: Icons.person_search,
    title: 'No employees found',
    message: controller.hasExtraFilters
        ? 'Try a different search or filter.'
        : 'Add your first employee to get started.',
  );
}

/// Pill-shaped dropdown used for branch / role / sort filters.
class _MenuChip<T> extends StatelessWidget {
  const _MenuChip({
    super.key,
    required this.icon,
    required this.label,
    required this.options,
    required this.onSelected,
    required this.maxWidth,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;
  final bool active;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: label,
      position: PopupMenuPosition.under,
      onSelected: (i) => onSelected(options[i].$1),
      itemBuilder: (_) => [for (final (i, o) in options.indexed) PopupMenuItem(value: i, child: Text(o.$2))],
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth), // never wider than the screen
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: active ? AppColors.brandSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? AppColors.brand : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: active ? AppColors.brand : AppColors.textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: active ? AppColors.brand : AppColors.textPrimary, fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.expand_more, size: 18, color: active ? AppColors.brand : AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
