import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../employees/data/employee.dart';
import '../../employees/state/employee_list_controller.dart' show LoadStatus;
import '../../employees/ui/employee_actions.dart';
import '../data/dashboard.dart';
import '../state/dashboard_controller.dart';
import 'charts.dart';
import 'kpi_tile.dart';

/// FR-15: workforce overview.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<DashboardController>();

    switch (c.status) {
      case LoadStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case LoadStatus.error:
        return MessageView(
          icon: Icons.cloud_off,
          title: 'Could not load the dashboard',
          message: c.errorMessage ?? '',
          action: FilledButton.icon(
            key: const Key('dashboard-retry'),
            onPressed: c.load,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        );
      case LoadStatus.ready:
        return RefreshIndicator(
          onRefresh: c.load,
          child: _Content(data: c.data!),
        );
    }
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final pad = w >= 700 ? 28.0 : 16.0;
        final k = data.kpis;
        int pct(int part, int whole) => whole == 0 ? 0 : (part * 100 / whole).round();

        final kpis = [
          KpiTile(
            label: 'Total staff',
            value: '${k.total}',
            icon: Icons.groups_outlined,
            footnote: 'Across ${data.byBranch.length} branches',
          ),
          KpiTile(
            label: 'Active',
            value: '${k.active}',
            icon: Icons.how_to_reg_outlined,
            meter: k.total == 0 ? 0 : k.active / k.total,
            footnote: '${pct(k.active, k.total)}% active · ${k.inactive} inactive',
          ),
          KpiTile(
            key: const Key('kpi-long-serving'),
            label: 'Long-serving (5+ yrs)',
            value: '${k.highlighted}',
            icon: Icons.workspace_premium_outlined,
            highlight: true,
            meter: k.active == 0 ? 0 : k.highlighted / k.active,
            footnote: '${pct(k.highlighted, k.active)}% of active staff',
          ),
          KpiTile(
            label: 'Avg tenure',
            value: '${k.avgTenureYears.toStringAsFixed(1)} yrs',
            icon: Icons.timelapse,
            footnote: 'Active staff',
          ),
          KpiTile(label: 'New hires', value: '${k.newHires90d}', icon: Icons.person_add_alt, footnote: 'Last 90 days'),
        ];

        final hires = SectionCard(
          title: 'Hiring trend',
          subtitle: 'New joiners per year, last 10 years',
          child: HiresChart(data: data.hiresByYear),
        );
        final branches = SectionCard(
          title: 'Headcount by branch',
          subtitle: 'Long-serving staff in green',
          child: BranchBars(data: data.byBranch),
        );
        final tenure = SectionCard(
          title: 'Tenure distribution',
          subtitle: 'All staff by whole years of service',
          child: TenureChart(data: data.tenureBuckets),
        );
        final roles = SectionCard(
          title: 'Staff by role',
          subtitle: 'Ranked by headcount',
          child: RoleMeters(data: data.byDesignation, total: k.total),
        );
        final milestones = SectionCard(
          title: 'Upcoming 5-year milestones',
          subtitle: 'Turning long-serving in the next 90 days',
          child: _MilestoneList(items: data.upcomingMilestones),
        );
        final recent = SectionCard(
          title: 'Recent hires',
          subtitle: 'Latest joiners',
          child: _EmployeeList(items: data.recentHires),
        );

        const gap = SizedBox(width: 16, height: 16);

        final List<Widget> sections;
        if (w >= 1100) {
          sections = [
            _row([hires, branches], [3, 2]),
            _row([tenure, roles, milestones], [1, 1, 1]),
            recent,
          ];
        } else if (w >= 700) {
          sections = [
            hires,
            _row([branches, tenure], [1, 1]),
            _row([roles, milestones], [1, 1]),
            recent,
          ];
        } else {
          sections = [hires, branches, tenure, roles, milestones, recent];
        }

        final kpiColumns = w >= 1100 ? 5 : (w >= 700 ? 3 : 2);

        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(pad, 4, pad, 96),
          children: [
            // Rows of tiles with equal height (a wrapped label in one tile no longer makes it taller than its neighbours).
            for (var r = 0; r < kpis.length; r += kpiColumns) ...[
              if (r > 0) const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = r; i < r + kpiColumns; i++) ...[
                      if (i > r) const SizedBox(width: 12),
                      Expanded(child: i < kpis.length ? kpis[i] : const SizedBox()),
                    ],
                  ],
                ),
              ),
            ],
            gap,
            for (final s in sections) ...[s, gap],
          ],
        );
      },
    );
  }

  /// Equal-height row of cards.
  Widget _row(List<Widget> children, List<int> flex) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(width: 16),
          Expanded(flex: flex[i], child: child),
        ],
      ],
    ),
  );
}

class _MilestoneList extends StatelessWidget {
  const _MilestoneList({required this.items});

  final List<Milestone> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('No milestones in the next 90 days.', style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    return Column(
      children: [
        for (final m in items.take(5))
          _PersonTile(
            employee: m.employee,
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.highlightBackground,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFB9DDBB)),
                  ),
                  child: Text(
                    m.daysUntil <= 1 ? 'Tomorrow' : 'in ${m.daysUntil} days',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.highlightText),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormat('d MMM').format(m.milestoneDate),
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _EmployeeList extends StatelessWidget {
  const _EmployeeList({required this.items});

  final List<Employee> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 900 ? 3 : (c.maxWidth >= 560 ? 2 : 1);
        final width = (c.maxWidth - 16 * (columns - 1)) / columns;
        return Wrap(
          spacing: 16,
          children: [
            for (final e in items)
              SizedBox(
                width: width,
                child: _PersonTile(
                  employee: e,
                  trailing: Text(
                    'Joined ${DateFormat('d MMM yyyy').format(e.joiningDate)}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.employee, required this.trailing});

  final Employee employee;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final e = employee;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => openEmployeeDetail(context, e),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        child: Row(
          children: [
            EmployeeAvatar(initials: e.initials, highlighted: e.isHighlighted, active: e.isActive, radius: 17),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${e.designation}${e.branch != null ? ' · ${e.branch}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Trailing (date / "in N days" pill) may shrink, so it never pushes the row past its width.
            Flexible(
              flex: 2,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: trailing),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
