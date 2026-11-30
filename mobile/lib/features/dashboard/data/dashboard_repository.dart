import '../../../core/api/api_client.dart';
import '../models/dashboard_models.dart';

class DashboardRepository {
  const DashboardRepository(this._api);

  final ApiClient _api;

  Future<DashboardData> fetchDashboard({int days = 7}) async {
    final summaryJson = await _api.get('/dashboard/summary');
    final dailyJson = await _api.get(
      '/dashboard/daily',
      queryParameters: {'days': days},
    );

    final summary = DashboardSummary.fromJson(
      summaryJson['data'] as Map<String, dynamic>? ?? {},
    );

    final daily = <DailyTotal>[];
    final dailyData = dailyJson['data'];
    if (dailyData is List) {
      for (final item in dailyData) {
        if (item is Map<String, dynamic>) {
          daily.add(DailyTotal.fromJson(item));
        }
      }
    }

    return DashboardData(summary: summary, daily: daily);
  }

  /// Data terpadu Dashboard Utama (satu request).
  Future<DashboardOverview> fetchOverview({int days = 7}) async {
    final json = await _api.get(
      '/dashboard/overview',
      queryParameters: {'days': days},
    );
    return DashboardOverview.fromJson(json['data'] as Map<String, dynamic>?);
  }

  /// Data terpadu Dashboard Bidang (satu request).
  Future<BidangDashboard> fetchBidangDashboard(
    int bidangId, {
    int days = 7,
  }) async {
    final json = await _api.get(
      '/dashboard/bidang/$bidangId',
      queryParameters: {'days': days},
    );
    return BidangDashboard.fromJson(json['data'] as Map<String, dynamic>?);
  }

  Future<StatisticsData> fetchStatistics() async {
    final dailyJson = await _api.get(
      '/dashboard/daily',
      queryParameters: {'days': 30},
    );
    final weeklyJson = await _api.get('/dashboard/weekly');
    final monthlyJson = await _api.get('/dashboard/monthly');
    final yearlyJson = await _api.get('/dashboard/yearly');
    final categoriesJson = await _api.get('/dashboard/categories');
    final teamsJson = await _api.get('/dashboard/team-performance');
    final usersJson = await _api.get('/dashboard/user-performance');

    return StatisticsData(
      daily: _parseList(dailyJson['data'], DailyTotal.fromJson),
      weekly: _parseList(weeklyJson['data'], WeeklyTotal.fromJson),
      monthly: _parseList(monthlyJson['data'], MonthlyTotal.fromJson),
      yearly: _parseList(yearlyJson['data'], YearlyTotal.fromJson),
      categories: _parseList(categoriesJson['data'], NamedCount.fromJson),
      teams: _parseList(teamsJson['data'], NamedCount.fromJson),
      users: _parseList(usersJson['data'], NamedCount.fromJson),
    );
  }

  List<T> _parseList<T>(
    dynamic data,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final result = <T>[];
    if (data is List) {
      for (final item in data) {
        if (item is Map<String, dynamic>) {
          result.add(fromJson(item));
        }
      }
    }
    return result;
  }
}
