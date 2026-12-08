import 'package:flutter/foundation.dart';

import '../../../core/api_client.dart';
import '../../employees/state/employee_list_controller.dart' show LoadStatus;
import '../data/dashboard.dart';
import '../data/dashboard_repository.dart';

class DashboardController extends ChangeNotifier {
  DashboardController(this._repository);

  final DashboardRepository _repository;

  LoadStatus status = LoadStatus.loading;
  DashboardData? data;
  String? errorMessage;
  int _requestId = 0;

  Future<void> load() async {
    final id = ++_requestId;
    if (data == null) {
      status = LoadStatus.loading;
      notifyListeners();
    }
    try {
      final result = await _repository.fetch();
      if (id != _requestId) return;
      data = result;
      errorMessage = null;
      status = LoadStatus.ready;
    } on ApiException catch (e) {
      if (id != _requestId) return;
      errorMessage = e.message;
      status = LoadStatus.error;
    } catch (e) {
      if (id != _requestId) return;
      errorMessage = 'Something went wrong: $e';
      status = LoadStatus.error;
    }
    notifyListeners();
  }
}
