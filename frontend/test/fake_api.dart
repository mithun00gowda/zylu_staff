import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zylu_staff/core/api_client.dart';
import 'package:zylu_staff/features/dashboard/data/dashboard_repository.dart';
import 'package:zylu_staff/features/employees/data/employee_repository.dart';
import 'package:zylu_staff/main.dart';

import 'fixtures.dart';

/// In-memory stand-in for the Laravel API, routed by path. Records every request.
class FakeApi {
  FakeApi(this.employees);

  List<Map<String, dynamic>> employees;
  bool offline = false;
  final requests = <http.Request>[];

  late final client = MockClient((req) async {
    requests.add(req);
    if (offline) throw http.ClientException('Connection refused');
    final path = req.url.path;

    if (path == '/api/dashboard') return _json({'data': dashboardJson(employees)});
    if (path == '/api/lookups') {
      return _json({
        'data': {
          'branches': ['HSR Layout', 'Indiranagar'],
          'designations': ['Receptionist', 'Senior Stylist'],
        },
      });
    }
    if (path == '/api/employees' && req.method == 'GET') {
      var list = employees;
      if (req.url.queryParameters['highlighted'] == '1') {
        list = list.where((e) => e['is_highlighted'] == true).toList();
      }
      return http.Response(listResponse(list, all: employees), 200);
    }
    if (path == '/api/employees' && req.method == 'POST') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      if (employees.any((e) => e['email'] == body['email'])) {
        return _json({
          'message': 'The email has already been taken.',
          'errors': {
            'email': ['The email has already been taken.'],
          },
        }, 422);
      }
      final created = employeeJson(
        id: employees.length + 100,
        name: body['name'] as String,
        highlighted: false,
        years: 0,
      );
      employees = [...employees, created];
      return _json({'data': created}, 201);
    }
    final match = RegExp(r'^/api/employees/(\d+)$').firstMatch(path);
    if (match != null) {
      final id = int.parse(match.group(1)!);
      if (req.method == 'DELETE') {
        employees = employees.where((e) => e['id'] != id).toList();
        return http.Response('', 204);
      }
      if (req.method == 'PUT') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        final e = {...employees.firstWhere((e) => e['id'] == id), ...body};
        if (body['is_active'] == false) e['is_highlighted'] = false;
        employees = [for (final x in employees) x['id'] == id ? e : x];
        return _json({'data': e});
      }
    }
    return _json({'message': 'Resource not found.'}, 404);
  });

  ZyluStaffApp app() {
    final api = ApiClient(baseUrl: 'http://api.test/api', client: client);
    return ZyluStaffApp(employeeRepository: EmployeeRepository(api), dashboardRepository: DashboardRepository(api));
  }

  Iterable<http.Request> called(String method, String path) =>
      requests.where((r) => r.method == method && r.url.path == path);

  static http.Response _json(Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
}
