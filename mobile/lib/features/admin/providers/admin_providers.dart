import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/admin_repository.dart';
import '../models/admin_models.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(apiClientProvider));
});

final referenceListsProvider =
    FutureProvider.autoDispose<
      ({List<AdminTim> tims, List<AdminBidang> bidang})
    >((ref) async {
      final repo = ref.watch(adminRepositoryProvider);
      final results = await Future.wait([repo.fetchTims(), repo.fetchBidang()]);
      return (
        tims: results[0] as List<AdminTim>,
        bidang: results[1] as List<AdminBidang>,
      );
    });

class UsersController extends AsyncNotifier<List<AdminUser>> {
  @override
  Future<List<AdminUser>> build() async {
    return ref.watch(adminRepositoryProvider).fetchUsers();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(adminRepositoryProvider).fetchUsers(),
    );
  }

  Future<void> addUser(Map<String, dynamic> data) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.createUser(
      nama: data['nama'],
      email: data['email'],
      password: data['password'],
      role: data['role'],
      timId: data['timId'] as int?,
      nip: data['nip'],
      jabatan: data['jabatan'],
      statusAktif: data['statusAktif'] as bool? ?? true,
    );
    await refresh();
  }

  Future<void> editUser(int id, Map<String, dynamic> data) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.updateUser(
      id,
      nama: data['nama'],
      email: data['email'],
      role: data['role'],
      password: data['password'],
      timId: data['timId'] as int?,
      nip: data['nip'],
      jabatan: data['jabatan'],
      statusAktif: data['statusAktif'] as bool? ?? true,
    );
    await refresh();
  }

  Future<void> removeUser(int id) async {
    await ref.read(adminRepositoryProvider).deleteUser(id);
    await refresh();
  }

  Future<void> setActive(int id, bool statusAktif) async {
    final repo = ref.read(adminRepositoryProvider);
    final users = state.valueOrNull ?? [];
    final user = users.where((u) => u.id == id).firstOrNull;
    if (user == null) return;
    await repo.updateUser(
      id,
      nama: user.nama,
      email: user.email,
      role: user.role,
      timId: user.timId,
      nip: user.nip,
      jabatan: user.jabatan,
      statusAktif: statusAktif,
    );
    await refresh();
  }
}

final usersControllerProvider =
    AsyncNotifierProvider<UsersController, List<AdminUser>>(
      UsersController.new,
    );

enum ActivityDatePreset {
  semua,
  hariIni,
  tujuhHari,
  tigaPuluhHari,
  bulanIni,
  custom,
}

class ActivityLogFilter {
  const ActivityLogFilter({
    this.search,
    this.jenis = '',
    this.preset = ActivityDatePreset.semua,
    this.customFrom,
    this.customTo,
    this.pegawaiId,
    this.bidangId,
    this.timId,
    this.sortDesc = true,
  });

  final String? search;
  final String jenis;
  final ActivityDatePreset preset;
  final DateTime? customFrom;
  final DateTime? customTo;
  final int? pegawaiId;
  final int? bidangId;
  final int? timId;
  final bool sortDesc;

  static String _fmt(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String? get dateFrom {
    final now = DateTime.now();
    switch (preset) {
      case ActivityDatePreset.semua:
        return null;
      case ActivityDatePreset.hariIni:
        return _fmt(now);
      case ActivityDatePreset.tujuhHari:
        return _fmt(now.subtract(const Duration(days: 6)));
      case ActivityDatePreset.tigaPuluhHari:
        return _fmt(now.subtract(const Duration(days: 29)));
      case ActivityDatePreset.bulanIni:
        return _fmt(DateTime(now.year, now.month, 1));
      case ActivityDatePreset.custom:
        return customFrom == null ? null : _fmt(customFrom!);
    }
  }

  String? get dateTo {
    if (preset == ActivityDatePreset.semua) return null;
    if (preset == ActivityDatePreset.custom) {
      return customTo == null ? null : _fmt(customTo!);
    }
    return _fmt(DateTime.now());
  }

  bool get hasActiveFilter =>
      (search != null && search!.isNotEmpty) ||
      jenis.isNotEmpty ||
      preset != ActivityDatePreset.semua ||
      pegawaiId != null ||
      bidangId != null ||
      timId != null;

  ActivityLogFilter copyWith({
    String? Function()? search,
    String? jenis,
    ActivityDatePreset? preset,
    DateTime? Function()? customFrom,
    DateTime? Function()? customTo,
    int? Function()? pegawaiId,
    int? Function()? bidangId,
    int? Function()? timId,
    bool? sortDesc,
  }) {
    return ActivityLogFilter(
      search: search != null ? search() : this.search,
      jenis: jenis ?? this.jenis,
      preset: preset ?? this.preset,
      customFrom: customFrom != null ? customFrom() : this.customFrom,
      customTo: customTo != null ? customTo() : this.customTo,
      pegawaiId: pegawaiId != null ? pegawaiId() : this.pegawaiId,
      bidangId: bidangId != null ? bidangId() : this.bidangId,
      timId: timId != null ? timId() : this.timId,
      sortDesc: sortDesc ?? this.sortDesc,
    );
  }
}

const activityTypeOptions = <(String, String)>[
  ('', 'Semua aktivitas'),
  ('login', 'Login'),
  ('logout', 'Logout'),
  ('tiket_dibuat', 'Membuat aduan'),
  ('take_over', 'Mengambil alih aduan'),
  ('oper_tiket', 'Transfer aduan'),
  ('tiket_dikembalikan', 'Mengembalikan ke Belum Ditugaskan'),
  ('menetapkan_kategori', 'Mengubah kategori'),
  ('ubah_prioritas', 'Mengubah prioritas'),
  ('membalas_pesan', 'Mengirim pesan'),
  ('case_close', 'Menutup aduan'),
  ('sla_breach', 'Pelanggaran SLA'),
  ('label_added', 'Menambah label'),
  ('label_removed', 'Menghapus label'),
  ('disposition_added', 'Menambah disposisi'),
  ('ubah_password', 'Mengubah password'),
  ('tambah_pengguna', 'Menambah pegawai'),
  ('ubah_pengguna', 'Mengubah pegawai'),
  ('hapus_pengguna', 'Menghapus pegawai'),
  ('tambah_tim', 'Menambah tim'),
  ('ubah_tim', 'Mengubah tim'),
  ('hapus_tim', 'Menghapus tim'),
  ('tambah_bidang', 'Menambah bidang'),
  ('ubah_bidang', 'Mengubah bidang'),
  ('hapus_bidang', 'Menghapus bidang'),
  ('tambah_kategori', 'Menambah kategori'),
  ('ubah_kategori', 'Mengubah kategori'),
  ('hapus_kategori', 'Menghapus kategori'),
  ('tiket_dihapus', 'Menghapus aduan'),
];

class ActivityLogController extends AsyncNotifier<ActivityLogPage> {
  ActivityLogFilter _filter = const ActivityLogFilter();

  ActivityLogFilter get filter => _filter;

  @override
  Future<ActivityLogPage> build() async {
    return _fetch(page: 1);
  }

  Future<ActivityLogPage> _fetch({required int page}) {
    final f = _filter;
    return ref
        .read(adminRepositoryProvider)
        .fetchActivityLogs(
          search: f.search,
          jenis: f.jenis.isEmpty ? null : f.jenis,
          dateFrom: f.dateFrom,
          dateTo: f.dateTo,
          pegawaiId: f.pegawaiId,
          bidangId: f.bidangId,
          timId: f.timId,
          sort: f.sortDesc ? 'desc' : 'asc',
          page: page,
        );
  }

  Future<void> applyFilter(ActivityLogFilter filter) async {
    _filter = filter;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(page: 1));
  }

  Future<void> reset() => applyFilter(const ActivityLogFilter());

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => _fetch(page: 1));
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || state.isLoading) return;
    final next = await _fetch(page: current.currentPage + 1);
    state = AsyncData(
      ActivityLogPage(
        items: [...current.items, ...next.items],
        currentPage: next.currentPage,
        lastPage: next.lastPage,
        total: next.total,
      ),
    );
  }

  Future<String?> exportCsv() async {
    final f = _filter;
    final bytes = await ref
        .read(adminRepositoryProvider)
        .exportActivityLogsCsv(
          search: f.search,
          jenis: f.jenis.isEmpty ? null : f.jenis,
          dateFrom: f.dateFrom,
          dateTo: f.dateTo,
          pegawaiId: f.pegawaiId,
          bidangId: f.bidangId,
          timId: f.timId,
          sort: f.sortDesc ? 'desc' : 'asc',
        );
    if (bytes.isEmpty) return null;
    final dir = Directory.systemTemp;
    final file = File(
      '${dir.path}/log-aktivitas-${DateTime.now().millisecondsSinceEpoch}.csv',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}

final activityLogControllerProvider =
    AsyncNotifierProvider<ActivityLogController, ActivityLogPage>(
      ActivityLogController.new,
    );

class TimsController extends AsyncNotifier<List<AdminTim>> {
  @override
  Future<List<AdminTim>> build() async {
    return ref.watch(adminRepositoryProvider).fetchTims();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(adminRepositoryProvider).fetchTims(),
    );
  }

  Future<void> addTim(Map<String, dynamic> data) async {
    await ref
        .read(adminRepositoryProvider)
        .createTim(
          namaTim: data['namaTim'],
          deskripsi: data['deskripsi'],
          bidangId: data['bidangId'] as int?,
        );
    await refresh();
  }

  Future<void> editTim(int id, Map<String, dynamic> data) async {
    await ref
        .read(adminRepositoryProvider)
        .updateTim(
          id,
          namaTim: data['namaTim'],
          deskripsi: data['deskripsi'],
          bidangId: data['bidangId'] as int?,
        );
    await refresh();
  }

  Future<void> removeTim(int id) async {
    await ref.read(adminRepositoryProvider).deleteTim(id);
    await refresh();
  }
}

final timsControllerProvider =
    AsyncNotifierProvider<TimsController, List<AdminTim>>(TimsController.new);

class BidangController extends AsyncNotifier<List<AdminBidang>> {
  @override
  Future<List<AdminBidang>> build() async {
    return ref.watch(adminRepositoryProvider).fetchBidang();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(adminRepositoryProvider).fetchBidang(),
    );
  }

  Future<void> addBidang(String nama) async {
    await ref.read(adminRepositoryProvider).createBidang(nama);
    await refresh();
  }

  Future<void> editBidang(int id, String nama) async {
    await ref.read(adminRepositoryProvider).updateBidang(id, nama);
    await refresh();
  }

  Future<void> removeBidang(int id) async {
    await ref.read(adminRepositoryProvider).deleteBidang(id);
    await refresh();
  }
}

final bidangControllerProvider =
    AsyncNotifierProvider<BidangController, List<AdminBidang>>(
      BidangController.new,
    );

class CategoriesController extends AsyncNotifier<List<AdminCategory>> {
  @override
  Future<List<AdminCategory>> build() async {
    return ref.watch(adminRepositoryProvider).fetchCategories();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(adminRepositoryProvider).fetchCategories(),
    );
  }

  Future<void> addCategory(Map<String, dynamic> data) async {
    await ref
        .read(adminRepositoryProvider)
        .createCategory(
          namaKategori: data['namaKategori'],
          bidangId: data['bidangId'] as int?,
          defaultTimId: data['defaultTimId'] as int?,
        );
    await refresh();
  }

  Future<void> editCategory(int id, Map<String, dynamic> data) async {
    await ref
        .read(adminRepositoryProvider)
        .updateCategory(
          id,
          namaKategori: data['namaKategori'],
          bidangId: data['bidangId'] as int?,
          defaultTimId: data['defaultTimId'] as int?,
        );
    await refresh();
  }

  Future<void> removeCategory(int id) async {
    await ref.read(adminRepositoryProvider).deleteCategory(id);
    await refresh();
  }
}

final categoriesControllerProvider =
    AsyncNotifierProvider<CategoriesController, List<AdminCategory>>(
      CategoriesController.new,
    );

class ChatbotMessagesController
    extends AsyncNotifier<List<AdminChatbotMessage>> {
  @override
  Future<List<AdminChatbotMessage>> build() async {
    return ref.watch(adminRepositoryProvider).fetchChatbotMessages();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(adminRepositoryProvider).fetchChatbotMessages(),
    );
  }

  Future<void> addMessage({
    required String key,
    required String label,
    required String body,
  }) async {
    await ref
        .read(adminRepositoryProvider)
        .createChatbotMessage(key: key, label: label, body: body);
    await refresh();
  }

  Future<void> editMessage(int id, String body, {String? label}) async {
    await ref
        .read(adminRepositoryProvider)
        .updateChatbotMessage(id, label: label, body: body);
    await refresh();
  }

  Future<void> deleteMessage(int id) async {
    await ref.read(adminRepositoryProvider).deleteChatbotMessage(id);
    await refresh();
  }

  Future<void> toggleActive(AdminChatbotMessage message) async {
    await ref
        .read(adminRepositoryProvider)
        .updateChatbotMessage(message.id, isActive: !message.isActive);
    await refresh();
  }
}

final chatbotMessagesControllerProvider =
    AsyncNotifierProvider<ChatbotMessagesController, List<AdminChatbotMessage>>(
      ChatbotMessagesController.new,
    );

class ChatbotSettingsController extends AsyncNotifier<AdminChatbotSettings> {
  @override
  Future<AdminChatbotSettings> build() async {
    return ref.watch(adminRepositoryProvider).fetchChatbotSettings();
  }

  Future<void> save({
    required String officeStart,
    required String officeEnd,
  }) async {
    final updated = await ref
        .read(adminRepositoryProvider)
        .updateChatbotSettings(officeStart: officeStart, officeEnd: officeEnd);
    state = AsyncData(updated);
  }
}

final chatbotSettingsControllerProvider =
    AsyncNotifierProvider<ChatbotSettingsController, AdminChatbotSettings>(
      ChatbotSettingsController.new,
    );

final timDetailProvider = FutureProvider.family<TimDetail, int>((ref, id) {
  return ref.watch(adminRepositoryProvider).fetchTimDetail(id);
});

final bidangDetailProvider = FutureProvider.family<BidangDetail, int>((
  ref,
  id,
) {
  return ref.watch(adminRepositoryProvider).fetchBidangDetail(id);
});
