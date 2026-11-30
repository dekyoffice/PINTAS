import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../../../core/api/api_exception.dart';
import '../data/dashboard_repository.dart';
import '../models/dashboard_models.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.watch(apiClientProvider));
});

final statisticsControllerProvider = FutureProvider.autoDispose<StatisticsData>(
  (ref) {
    return ref.watch(dashboardRepositoryProvider).fetchStatistics();
  },
);

String _errorMessage(Object error) {
  if (error is ApiException) return error.message;
  return error.toString();
}

/// State Dashboard Utama dengan loading terpisah:
/// - [isLoadingInitial] — pertama kali dimuat (skeleton).
/// - [isRefreshing] — penyegaran di latar belakang (data tetap tampil).
class DashboardOverviewState {
  const DashboardOverviewState({
    this.data,
    this.isLoadingInitial = false,
    this.isRefreshing = false,
    this.error,
  });

  final DashboardOverview? data;
  final bool isLoadingInitial;
  final bool isRefreshing;
  final String? error;

  DashboardOverviewState copyWith({
    DashboardOverview? data,
    bool? isLoadingInitial,
    bool? isRefreshing,
    String? error,
    bool clearError = false,
  }) {
    return DashboardOverviewState(
      data: data ?? this.data,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class DashboardOverviewController extends Notifier<DashboardOverviewState> {
  @override
  DashboardOverviewState build() {
    Future.microtask(_loadInitial);
    return const DashboardOverviewState(isLoadingInitial: true);
  }

  Future<void> _loadInitial() async {
    try {
      final data = await ref.read(dashboardRepositoryProvider).fetchOverview();
      state = state.copyWith(
        data: data,
        isLoadingInitial: false,
        clearError: true,
      );
    } on Exception catch (e) {
      state = state.copyWith(isLoadingInitial: false, error: _errorMessage(e));
    }
  }

  /// Penyegaran non-destruktif: data lama tetap tampil.
  Future<void> refresh() async {
    if (state.isLoadingInitial) return;
    if (state.data == null) {
      await _loadInitial();
      return;
    }
    if (state.isRefreshing) return;
    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final data = await ref.read(dashboardRepositoryProvider).fetchOverview();
      state = state.copyWith(data: data, isRefreshing: false, clearError: true);
    } on Exception catch (e) {
      state = state.copyWith(isRefreshing: false, error: _errorMessage(e));
    }
  }

  Future<void> retry() async {
    if (state.data == null) {
      state = state.copyWith(isLoadingInitial: true, clearError: true);
      await _loadInitial();
    } else {
      await refresh();
    }
  }
}

final dashboardOverviewControllerProvider =
    NotifierProvider<DashboardOverviewController, DashboardOverviewState>(
      DashboardOverviewController.new,
    );

/// State Dashboard Bidang (family per id bidang).
class DashboardBidangState {
  const DashboardBidangState({
    this.data,
    this.isLoadingInitial = false,
    this.isRefreshing = false,
    this.error,
  });

  final BidangDashboard? data;
  final bool isLoadingInitial;
  final bool isRefreshing;
  final String? error;

  DashboardBidangState copyWith({
    BidangDashboard? data,
    bool? isLoadingInitial,
    bool? isRefreshing,
    String? error,
    bool clearError = false,
  }) {
    return DashboardBidangState(
      data: data ?? this.data,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class DashboardBidangController
    extends FamilyNotifier<DashboardBidangState, int> {
  int _days = 7;

  @override
  DashboardBidangState build(int bidangId) {
    Future.microtask(_loadInitial);
    return const DashboardBidangState(isLoadingInitial: true);
  }

  Future<void> _loadInitial() async {
    try {
      final data = await ref
          .read(dashboardRepositoryProvider)
          .fetchBidangDashboard(arg, days: _days);
      state = state.copyWith(
        data: data,
        isLoadingInitial: false,
        clearError: true,
      );
    } on Exception catch (e) {
      state = state.copyWith(isLoadingInitial: false, error: _errorMessage(e));
    }
  }

  Future<void> refresh() async {
    if (state.isLoadingInitial) return;
    if (state.data == null) {
      await _loadInitial();
      return;
    }
    if (state.isRefreshing) return;
    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final data = await ref
          .read(dashboardRepositoryProvider)
          .fetchBidangDashboard(arg, days: _days);
      state = state.copyWith(data: data, isRefreshing: false, clearError: true);
    } on Exception catch (e) {
      state = state.copyWith(isRefreshing: false, error: _errorMessage(e));
    }
  }

  /// Ubah periode tren lalu muat ulang.
  Future<void> setDays(int days) async {
    if (days == _days && state.data != null) return;
    _days = days;
    await refresh();
  }

  Future<void> retry() async {
    if (state.data == null) {
      state = state.copyWith(isLoadingInitial: true, clearError: true);
      await _loadInitial();
    } else {
      await refresh();
    }
  }
}

final dashboardBidangControllerProvider =
    NotifierProvider.family<
      DashboardBidangController,
      DashboardBidangState,
      int
    >(DashboardBidangController.new);

/// Tab aktif pada HomeShell (0=Dashboard, 1=Tiket, 2=Arsip, ...).
class HomeTabController extends Notifier<int> {
  @override
  int build() => 0;

  void setIndex(int index) => state = index;
}

final homeTabControllerProvider = NotifierProvider<HomeTabController, int>(
  HomeTabController.new,
);

/// Permintaan filter status dari halaman lain (mis. kartu ringkasan
/// Dashboard). Halaman Daftar Tiket membaca & membersihkan permintaan ini.
class TicketFilterRequestController extends Notifier<String?> {
  @override
  String? build() => null;

  void request(String status) => state = status;

  void clear() => state = null;
}

final ticketFilterRequestProvider =
    NotifierProvider<TicketFilterRequestController, String?>(
      TicketFilterRequestController.new,
    );

/// Mode tampilan menu Dashboard: 0 = Dashboard Utama, 1 = Dashboard Bidang.
class DashboardModeController extends Notifier<int> {
  @override
  int build() => 0;

  void showUtama() => state = 0;

  void showBidang() => state = 1;
}

final dashboardModeControllerProvider =
    NotifierProvider<DashboardModeController, int>(DashboardModeController.new);

/// Bidang yang sedang dipilih pada mode Dashboard Bidang.
class SelectedBidangController extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int id) => state = id;
}

final selectedBidangIdProvider =
    NotifierProvider<SelectedBidangController, int?>(
      SelectedBidangController.new,
    );
