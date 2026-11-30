import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../../dashboard/models/dashboard_models.dart';
import '../data/ticket_repository.dart';
import 'ticket_providers.dart';

class TicketCountsController extends Notifier<DashboardSummary?> {
  @override
  DashboardSummary? build() => null;

  Future<void> refresh() async {
    try {
      final api = ref.read(apiClientProvider);
      final json = await api.get('/dashboard/summary');
      state = DashboardSummary.fromJson(
        json['data'] as Map<String, dynamic>? ?? {},
      );
    } catch (_) {
      // gagal mengambil hitungan, biarkan nilai saat ini
    }
    await ref.read(ticketBadgeControllerProvider.notifier).refresh();
  }
}

final ticketCountsControllerProvider =
    NotifierProvider<TicketCountsController, DashboardSummary?>(
      TicketCountsController.new,
    );

/// Badge menu Aduan: jumlah aduan yang benar-benar terlihat di halaman Aduan.
/// - Super Admin: seluruh aduan (halaman Aduan menampilkan semuanya).
/// - Pegawai: aduan belum ditugaskan (pegawai kosong) + aduan yang diambil saya.
/// Disamakan dengan badge menu Aduan di web agar angkanya konsisten.
class TicketBadgeController extends Notifier<int> {
  @override
  int build() {
    Future.microtask(refresh);
    return 0;
  }

  Future<void> refresh() async {
    try {
      final repo = ref.read(ticketRepositoryProvider);
      final isAdmin =
          ref.read(authControllerProvider).valueOrNull?.isSuperAdmin ?? false;

      if (isAdmin) {
        final all = await repo.fetchTickets(const TicketFilter());
        state = all.meta.total;
        return;
      }

      final unassigned = await repo.fetchTickets(
        const TicketFilter(unassigned: true),
      );
      final mine = await repo.fetchTickets(const TicketFilter(mine: true));
      state = unassigned.meta.total + mine.meta.total;
    } catch (_) {
      // biarkan nilai saat ini bila gagal
    }
  }
}

final ticketBadgeControllerProvider =
    NotifierProvider<TicketBadgeController, int>(TicketBadgeController.new);
