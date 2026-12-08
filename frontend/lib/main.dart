import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/config.dart';
import 'core/theme.dart';
import 'features/dashboard/data/dashboard_repository.dart';
import 'features/dashboard/state/dashboard_controller.dart';
import 'features/employees/data/employee_repository.dart';
import 'features/employees/state/employee_list_controller.dart';
import 'features/shell/app_shell.dart';

void main() {
  final api = ApiClient(baseUrl: AppConfig.apiBaseUrl);
  runApp(ZyluStaffApp(employeeRepository: EmployeeRepository(api), dashboardRepository: DashboardRepository(api)));
}

class ZyluStaffApp extends StatelessWidget {
  const ZyluStaffApp({super.key, required this.employeeRepository, required this.dashboardRepository});

  final EmployeeRepository employeeRepository;
  final DashboardRepository dashboardRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DashboardController(dashboardRepository)..load()),
        ChangeNotifierProvider(
          create: (context) =>
              EmployeeListController(
                  employeeRepository,
                  // Any add/edit/delete refreshes the dashboard too (FR-18).
                  onDataChanged: () => context.read<DashboardController>().load(),
                )
                ..load()
                ..loadLookups(),
        ),
      ],
      child: MaterialApp(
        title: 'Zylu Staff',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const AppShell(),
      ),
    );
  }
}
