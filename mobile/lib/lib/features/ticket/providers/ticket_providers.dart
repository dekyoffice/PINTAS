import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../../../core/api/api_exception.dart';
import '../data/ticket_repository.dart';
import '../models/ticket_models.dart';

// Untuk tracking tiket yang sudah pernah dibuka (sudah dibaca sekali)
final readTicketIdsProvider = StateProvider<Set<int>>((ref) => <int>{});

final ticketRepositoryProvider = Provider<TicketRepository>((ref) {
  return TicketRepository(ref.watch(apiClientProvider));
});

class TicketsState {
  const TicketsState({
    this.items = const [],
    this.meta = const PaginatedMeta(
      currentPage: 1,
      lastPage: 1,
      perPage: 20,
      total: 0,
    ),
    this.filter = const TicketFilter(),
  });

  final List<Ticket> items;
  final PaginatedMeta meta;
  final TicketFilter filter;

  bool get hasMore => meta.currentPage < meta.lastPage;

  TicketsState copyWith({
    List<Ticket>? items,
    PaginatedMeta? meta,
    TicketFilter? filter,
  }) {
    return TicketsState(
      items: items ?? this.items,
      meta: meta ?? this.meta,
      filter: filter ?? this.filter,
    );
  }
}

/// State halaman Daftar Tiket dengan status loading yang terpisah:
///
/// 1. [isLoadingInitial] — data pertama kali belum tersedia (Logo Loader).
/// 2. [isRefreshing] — data sudah ada, sedang disegarkan di latar belakang.
/// 3. [isLoadingMore] — memuat halaman berikutnya (paginasi).
/// 4. [isFiltering] — berganti filter (status/pencarian), indikator kecil.
/// 5. [initialError] — gagal memuat data pertama kali (halaman error).
/// 6. [error] — kegagalan refresh/paginasi saat data masih ada (transien).
class TicketListViewState {
  const TicketListViewState({
    this.items = const [],
    this.meta = const PaginatedMeta(
      currentPage: 1,
      lastPage: 1,
      perPage: 20,
      total: 0,
    ),
    this.filter = const TicketFilter(),
    this.isLoadingInitial = false,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.isFiltering = false,
    this.initialError,
    this.error,
  });

  final List<Ticket> items;
  final PaginatedMeta meta;
  final TicketFilter filter;
  final bool isLoadingInitial;
  final bool isRefreshing;
  final bool isLoadingMore;
  final bool isFiltering;
  final String? initialError;
  final String? error;

  bool get hasMore => meta.currentPage < meta.lastPage;

  bool get hasData => items.isNotEmpty;

  TicketListViewState copyWith({
    List<Ticket>? items,
    PaginatedMeta? meta,
    TicketFilter? filter,
    bool? isLoadingInitial,
    bool? isRefreshing,
    bool? isLoadingMore,
    bool? isFiltering,
    String? initialError,
    String? error,
    bool clearInitialError = false,
    bool clearError = false,
  }) {
    return TicketListViewState(
      items: items ?? this.items,
      meta: meta ?? this.meta,
      filter: filter ?? this.filter,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isFiltering: isFiltering ?? this.isFiltering,
      initialError: clearInitialError
          ? null
          : (initialError ?? this.initialError),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

String _errorMessage(Object error) {
  if (error is ApiException) return error.message;
  return error.toString();
}

/// Filter daftar aduan yang terakhir dipakai halaman Aduan, disimpan di luar
/// controller agar `ref.invalidate(ticketListControllerProvider)` (mis. setelah
/// mengambil alih aduan) tidak memuat ulang daftar dengan filter default —
/// akibatnya aduan milik sendiri ikut tampil di tab "Belum Ditugaskan".
final ticketListFilterProvider = StateProvider<TicketFilter>(
  (ref) => const TicketFilter(),
);

class TicketListController extends Notifier<TicketListViewState> {
  /// Nomor permintaan terakhir. Respons dari permintaan yang sudah digantikan
  /// (mis. pengguna cepat berpindah tab) diabaikan agar daftar tidak terisi
  /// data dari filter yang salah.
  int _requestId = 0;

  @override
  TicketListViewState build() {
    final filter = ref.read(ticketListFilterProvider);
    Future.microtask(_loadInitial);
    return TicketListViewState(isLoadingInitial: true, filter: filter);
  }

  Future<void> _loadInitial() async {
    final requestId = ++_requestId;
    final filter = state.filter;
    try {
      final page = await ref
          .read(ticketRepositoryProvider)
          .fetchTickets(filter);
      if (requestId != _requestId) return;
      state = state.copyWith(
        items: page.items,
        meta: page.meta,
        filter: filter,
        isLoadingInitial: false,
        clearInitialError: true,
        clearError: true,
      );
    } on Exception catch (e) {
      if (requestId != _requestId) return;
      state = state.copyWith(
        isLoadingInitial: false,
        initialError: _errorMessage(e),
        clearError: true,
      );
    }
  }

  /// Muat ulang. Jika belum ada data → jalur initial (Logo Loader);
  /// jika data sudah ada → tetap tampil dengan indikator kecil.
  Future<void> refresh() async {
    if (state.items.isEmpty) {
      await _loadInitial();
      return;
    }
    if (state.isRefreshing || state.isFiltering) return;
    state = state.copyWith(isRefreshing: true, clearError: true);
    final requestId = ++_requestId;
    final filter = state.filter;
    try {
      final page = await ref
          .read(ticketRepositoryProvider)
          .fetchTickets(filter);
      if (requestId != _requestId) return;
      state = state.copyWith(
        items: page.items,
        meta: page.meta,
        filter: filter,
        isRefreshing: false,
        clearError: true,
      );
    } on Exception catch (e) {
      if (requestId != _requestId) return;
      state = state.copyWith(isRefreshing: false, error: _errorMessage(e));
    }
  }

  /// Coba lagi dari halaman error (initial gagal) atau setelah data ada.
  Future<void> retry() async {
    if (state.items.isEmpty) {
      state = state.copyWith(isLoadingInitial: true, clearInitialError: true);
      await _loadInitial();
    } else {
      await refresh();
    }
  }

  /// Terapkan filter (status/pencarian). Berganti filter = kumpulan data yang
  /// berbeda, jadi tampilkan logo loading (diperkecil) sambil mengambil data
  /// baru. Durasi minimal 1600 ms agar logo sempat tampil utuh.
  Future<void> applyFilter(TicketFilter filter) async {
    // Ingat filter terakhir agar tetap dipakai saat controller di-invalidate.
    ref.read(ticketListFilterProvider.notifier).state = filter;
    final requestId = ++_requestId;
    state = state.copyWith(
      items: const [],
      filter: filter,
      isFiltering: true,
      isRefreshing: false,
      isLoadingMore: false,
      clearInitialError: true,
      clearError: true,
    );
    final stopwatch = Stopwatch()..start();
    try {
      final page = await ref
          .read(ticketRepositoryProvider)
          .fetchTickets(filter);
      final elapsed = stopwatch.elapsedMilliseconds;
      if (elapsed < 1600) {
        await Future<void>.delayed(Duration(milliseconds: 1600 - elapsed));
      }
      if (requestId != _requestId) return;
      state = state.copyWith(
        items: page.items,
        meta: page.meta,
        filter: filter,
        isFiltering: false,
        clearError: true,
      );
    } on Exception catch (e) {
      if (requestId != _requestId) return;
      state = state.copyWith(
        isFiltering: false,
        initialError: _errorMessage(e),
      );
    }
  }

  /// Paginasi: daftar tetap terlihat, indikator kecil di bagian bawah.
  Future<void> loadNextPage() async {
    if (state.isLoadingMore ||
        state.isRefreshing ||
        state.isLoadingInitial ||
        state.isFiltering ||
        !state.hasMore) {
      return;
    }
    state = state.copyWith(isLoadingMore: true);
    final requestId = ++_requestId;
    final nextFilter = state.filter.copyWith(page: state.meta.currentPage + 1);
    try {
      final page = await ref
          .read(ticketRepositoryProvider)
          .fetchTickets(nextFilter);
      if (requestId != _requestId) return;
      final current = state;
      state = current.copyWith(
        items: [...current.items, ...page.items],
        meta: page.meta,
        filter: nextFilter,
        isLoadingMore: false,
      );
    } on Exception catch (e) {
      if (requestId != _requestId) return;
      state = state.copyWith(isLoadingMore: false, error: _errorMessage(e));
    }
  }
}

final ticketListControllerProvider =
    NotifierProvider<TicketListController, TicketListViewState>(
      TicketListController.new,
    );

class ArchiveController extends AsyncNotifier<TicketsState> {
  @override
  Future<TicketsState> build() async {
    return _fetch(const TicketFilter(status: 'selesai'));
  }

  Future<TicketsState> _fetch(TicketFilter filter) async {
    final page = await ref.read(ticketRepositoryProvider).fetchTickets(filter);
    return TicketsState(items: page.items, meta: page.meta, filter: filter);
  }

  /// Non-destruktif: data lama tetap tampil saat proses berlangsung.
  Future<void> applyFilter(TicketFilter filter) async {
    try {
      final page = await ref
          .read(ticketRepositoryProvider)
          .fetchTickets(filter);
      state = AsyncData(
        TicketsState(items: page.items, meta: page.meta, filter: filter),
      );
    } on Exception {
      // pertahankan data lama
    }
  }

  /// Non-destruktif: data lama tetap tampil saat proses berlangsung.
  Future<void> refresh() async {
    final filter =
        state.valueOrNull?.filter ?? const TicketFilter(status: 'selesai');
    try {
      final page = await ref
          .read(ticketRepositoryProvider)
          .fetchTickets(filter);
      state = AsyncData(
        TicketsState(items: page.items, meta: page.meta, filter: filter),
      );
    } on Exception {
      // pertahankan data lama
    }
  }
}

final archiveControllerProvider =
    AsyncNotifierProvider<ArchiveController, TicketsState>(
      ArchiveController.new,
    );
