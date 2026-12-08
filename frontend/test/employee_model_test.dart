import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zylu_staff/core/api_client.dart';
import 'package:zylu_staff/features/employees/data/employee.dart';
import 'package:zylu_staff/features/employees/data/employee_repository.dart';

import 'fixtures.dart';

void main() {
  group('Employee.fromJson', () {
    test('parses every field, including server-computed ones', () {
      final e = Employee.fromJson(employeeJson());
      expect(e.id, 1);
      expect(e.employeeCode, 'ZY-0001');
      expect(e.joiningDate, DateTime(2018, 3, 12));
      expect(e.isActive, isTrue);
      expect(e.yearsOfService, 8);
      expect(e.isHighlighted, isTrue);
      expect(e.initials, 'AR');
    });

    test('handles nullable phone/branch', () {
      final json = employeeJson()
        ..['phone'] = null
        ..['branch'] = null;
      final e = Employee.fromJson(json);
      expect(e.phone, isNull);
      expect(e.branch, isNull);
    });
  });

  group('EmployeeRepository', () {
    test('maps filters and search to query params', () async {
      late Uri captured;
      final repo = EmployeeRepository(
        ApiClient(
          baseUrl: 'http://api.test/api',
          client: MockClient((req) async {
            captured = req.url;
            return http.Response(listResponse([employeeJson()]), 200);
          }),
        ),
      );

      final result = await repo.fetchEmployees(filter: EmployeeFilter.highlighted, search: ' rao ');
      expect(captured.path, '/api/employees');
      expect(captured.queryParameters, {'highlighted': '1', 'search': 'rao'});
      expect(result.employees.single.name, 'Ananya Rao');
      expect(result.meta.highlighted, 1);

      await repo.fetchEmployees(filter: EmployeeFilter.inactive);
      expect(captured.queryParameters, {'status': 'inactive'});
    });

    test('turns HTTP errors into ApiException with the server message', () async {
      final repo = EmployeeRepository(
        ApiClient(
          baseUrl: 'http://api.test/api',
          client: MockClient((_) async => http.Response('{"message":"Resource not found."}', 404)),
        ),
      );
      expect(
        repo.fetchEmployees(),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Resource not found.')),
      );
    });

    test('turns connection failures into a friendly ApiException', () async {
      final repo = EmployeeRepository(
        ApiClient(
          baseUrl: 'http://api.test/api',
          client: MockClient((_) async => throw http.ClientException('refused')),
        ),
      );
      expect(repo.fetchEmployees(), throwsA(isA<ApiException>()));
    });
  });
}
