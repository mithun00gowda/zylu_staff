import '../../../core/api_client.dart';
import 'employee.dart';

/// Filters map 1:1 to the API's query params (FR-2, FR-16).
enum EmployeeFilter { all, active, inactive, highlighted }

enum EmployeeSort {
  name('name', 'Name A–Z'),
  nameDesc('-name', 'Name Z–A'),
  longestServing('joining_date', 'Longest serving'),
  newest('-joining_date', 'Newest first');

  const EmployeeSort(this.param, this.label);
  final String param;
  final String label;
}

class EmployeeQuery {
  const EmployeeQuery({
    this.filter = EmployeeFilter.all,
    this.search = '',
    this.branch,
    this.designation,
    this.sort = EmployeeSort.name,
  });

  final EmployeeFilter filter;
  final String search;
  final String? branch;
  final String? designation;
  final EmployeeSort sort;

  Map<String, String> toParams() => {
    if (filter == EmployeeFilter.active) 'status': 'active',
    if (filter == EmployeeFilter.inactive) 'status': 'inactive',
    if (filter == EmployeeFilter.highlighted) 'highlighted': '1',
    if (search.trim().isNotEmpty) 'search': search.trim(),
    'branch': ?branch,
    'designation': ?designation,
    if (sort != EmployeeSort.name) 'sort': sort.param,
  };
}

class EmployeeRepository {
  EmployeeRepository(this._api);

  final ApiClient _api;

  Future<EmployeeListResult> fetchEmployees({
    EmployeeFilter filter = EmployeeFilter.all,
    String search = '',
    String? branch,
    String? designation,
    EmployeeSort sort = EmployeeSort.name,
  }) async {
    final query = EmployeeQuery(filter: filter, search: search, branch: branch, designation: designation, sort: sort);
    return EmployeeListResult.fromJson(await _api.getJson('/employees', query: query.toParams()));
  }

  Future<Lookups> fetchLookups() async =>
      Lookups.fromJson((await _api.getJson('/lookups'))['data'] as Map<String, dynamic>);

  Future<Employee> create(EmployeeInput input) async =>
      Employee.fromJson((await _api.postJson('/employees', input.toJson()))['data'] as Map<String, dynamic>);

  Future<Employee> update(int id, Map<String, dynamic> changes) async =>
      Employee.fromJson((await _api.putJson('/employees/$id', changes))['data'] as Map<String, dynamic>);

  Future<void> delete(int id) => _api.delete('/employees/$id');
}
