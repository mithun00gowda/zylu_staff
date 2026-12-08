import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/api_client.dart';
import '../data/employee.dart';
import '../data/employee_repository.dart';

enum LoadStatus { loading, ready, error }

/// State for the Employees page (FR-6 to FR-10, FR-16 to FR-18).
class EmployeeListController extends ChangeNotifier {
  EmployeeListController(this._repository, {this.onDataChanged});

  final EmployeeRepository _repository;

  /// Called after any create/update/delete so other screens (the dashboard) can refresh.
  final VoidCallback? onDataChanged;

  LoadStatus status = LoadStatus.loading;
  List<Employee> employees = const [];
  EmployeeMeta? meta;
  Lookups lookups = const Lookups();
  String? errorMessage;

  EmployeeFilter filter = EmployeeFilter.all;
  String search = '';
  String? branch;
  String? designation;
  EmployeeSort sort = EmployeeSort.name;

  Timer? _debounce;
  int _requestId = 0; // Drop responses from requests that were superseded.

  bool get hasExtraFilters =>
      branch != null || designation != null || search.isNotEmpty || filter != EmployeeFilter.all;

  Future<void> load() async {
    final requestId = ++_requestId;
    // Keep showing current data during refresh/filtering. Only show the full-screen loader the first time.
    if (meta == null) {
      status = LoadStatus.loading;
      notifyListeners();
    }
    try {
      final result = await _repository.fetchEmployees(
        filter: filter,
        search: search,
        branch: branch,
        designation: designation,
        sort: sort,
      );
      if (requestId != _requestId) return;
      employees = result.employees;
      meta = result.meta;
      errorMessage = null;
      status = LoadStatus.ready;
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      errorMessage = e.message;
      status = LoadStatus.error;
    } catch (e) {
      if (requestId != _requestId) return;
      errorMessage = 'Something went wrong: $e';
      status = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> loadLookups() async {
    try {
      lookups = await _repository.fetchLookups();
      notifyListeners();
    } catch (_) {
      // Non-critical: filters and the form fall back to free text.
    }
  }

  Future<void> refresh() => load();

  void setFilter(EmployeeFilter value) {
    if (value == filter) return;
    filter = value;
    notifyListeners();
    load();
  }

  void setSearch(String value) {
    search = value;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), load);
  }

  void setBranch(String? value) {
    branch = value;
    notifyListeners();
    load();
  }

  void setDesignation(String? value) {
    designation = value;
    notifyListeners();
    load();
  }

  void setSort(EmployeeSort value) {
    sort = value;
    notifyListeners();
    load();
  }

  void clearFilters() {
    filter = EmployeeFilter.all;
    branch = null;
    designation = null;
    notifyListeners();
    load();
  }

  // ---- Mutations (FR-18). Errors propagate so the UI can show them. ----

  Future<Employee> create(EmployeeInput input) async {
    final created = await _repository.create(input);
    await _afterMutation();
    return created;
  }

  Future<Employee> update(int id, EmployeeInput input) async {
    final updated = await _repository.update(id, input.toJson());
    await _afterMutation();
    return updated;
  }

  Future<Employee> setActive(Employee e, bool active) async {
    final updated = await _repository.update(e.id, {'is_active': active});
    await _afterMutation();
    return updated;
  }

  Future<void> delete(Employee e) async {
    await _repository.delete(e.id);
    await _afterMutation();
  }

  Future<void> _afterMutation() async {
    onDataChanged?.call();
    await Future.wait([load(), loadLookups()]);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
