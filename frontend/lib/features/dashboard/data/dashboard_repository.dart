import '../../../core/api_client.dart';
import 'dashboard.dart';

class DashboardRepository {
  DashboardRepository(this._api);

  final ApiClient _api;

  Future<DashboardData> fetch() async =>
      DashboardData.fromJson((await _api.getJson('/dashboard'))['data'] as Map<String, dynamic>);
}
