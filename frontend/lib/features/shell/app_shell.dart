import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../dashboard/state/dashboard_controller.dart';
import '../dashboard/ui/dashboard_screen.dart';
import '../employees/state/employee_list_controller.dart';
import '../employees/ui/employee_actions.dart';
import '../employees/ui/employees_screen.dart';

class _NavItem {
  const _NavItem(this.label, this.icon, this.selectedIcon, this.subtitle);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String subtitle;
}

const _items = [
  _NavItem(
    'Dashboard',
    Icons.space_dashboard_outlined,
    Icons.space_dashboard,
    'Workforce overview across all branches',
  ),
  _NavItem('Employees', Icons.badge_outlined, Icons.badge, 'Manage staff, roles and status'),
];

/// FR-13: sidebar on wide screens, bottom navigation on phones.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  static const wideBreakpoint = 900.0;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  // Web deep link: /?tab=employees opens the Employees page.
  int _index = Uri.base.queryParameters['tab'] == 'employees' ? 1 : 0;

  void _select(int i) => setState(() => _index = i);

  Future<void> _refresh() async {
    await Future.wait([context.read<DashboardController>().load(), context.read<EmployeeListController>().load()]);
  }

  Future<void> _add() async {
    final created = await openEmployeeForm(context);
    if (created != null && mounted) _select(1);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppShell.wideBreakpoint;
    final pages = const [DashboardScreen(), EmployeesScreen()];
    final body = IndexedStack(index: _index, children: pages);

    if (!wide) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_items[_index].label, style: const TextStyle(fontWeight: FontWeight.w700)),
          actions: [IconButton(tooltip: 'Refresh', onPressed: _refresh, icon: const Icon(Icons.refresh))],
        ),
        body: body,
        floatingActionButton: FloatingActionButton(
          key: const Key('add-employee-fab'),
          tooltip: 'Add employee',
          onPressed: _add,
          child: const Icon(Icons.person_add_alt_1),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.brandSoft,
          destinations: [
            for (final item in _items)
              NavigationDestination(icon: Icon(item.icon), selectedIcon: Icon(item.selectedIcon), label: item.label),
          ],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          _Sidebar(index: _index, onSelect: _select),
          Expanded(
            child: Column(
              children: [
                _TopBar(item: _items[_index], onRefresh: _refresh, onAdd: _add),
                Expanded(child: body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 232,
      color: AppColors.sidebar,
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF7B5CF0), AppColors.brand]),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Z',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Zylu Staff',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    Text(
                      'Employee management',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.sidebarMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const Padding(
            padding: EdgeInsets.only(left: 10, bottom: 8),
            child: Text('MENU', style: TextStyle(color: AppColors.sidebarMuted, fontSize: 11, letterSpacing: 1.2)),
          ),
          for (var i = 0; i < _items.length; i++)
            _SidebarTile(item: _items[i], selected: i == index, onTap: () => onSelect(i)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Color(0xFF2C2748),
                  child: Icon(Icons.storefront, size: 16, color: Colors.white),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Zylu Salon & Spa',
                        style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      Text('Owner · Admin', style: TextStyle(color: AppColors.sidebarMuted, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({required this.item, required this.selected, required this.onTap});

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? AppColors.brand : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          key: Key('nav-${item.label.toLowerCase()}'),
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          hoverColor: Colors.white.withValues(alpha: 0.06),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 20,
                  color: selected ? Colors.white : AppColors.sidebarMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : const Color(0xFFD6D3E8),
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.item, required this.onRefresh, required this.onAdd});

  final _NavItem item;
  final VoidCallback onRefresh;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.label, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(
                  '${item.subtitle} · ${DateFormat('EEE, d MMM yyyy').format(DateTime.now())}',
                  style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Refresh'),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            key: const Key('add-employee-button'),
            onPressed: onAdd,
            icon: const Icon(Icons.person_add_alt_1, size: 18),
            label: const Text('Add employee'),
          ),
        ],
      ),
    );
  }
}
