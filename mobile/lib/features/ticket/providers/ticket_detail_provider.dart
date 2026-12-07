import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ticket_models.dart';
import 'ticket_providers.dart';

class TicketDetailState {
  const TicketDetailState({required this.ticket, this.messages = const []});

  final Ticket ticket;
  final List<Message> messages;

  TicketDetailState copyWith({Ticket? ticket, List<Message>? messages}) {
    return TicketDetailState(
      ticket: ticket ?? this.ticket,
      messages: messages ?? this.messages,
    );
  }
}

class TicketDetailController
    extends FamilyAsyncNotifier<TicketDetailState, int> {
  @override
  Future<TicketDetailState> build(int ticketId) async {
    final repo = ref.watch(ticketRepositoryProvider);
    final ticket = await repo.fetchTicket(ticketId);
    final messages = await repo.fetchMessages(ticketId);
    return TicketDetailState(ticket: ticket, messages: messages);
  }

  Future<void> refresh() async {
    final id = arg;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(id));
  }

  /// Ambil ulang data tanpa mengubah state jadi loading, dipakai auto-refresh
  /// berkala agar halaman chat selalu ter-update tanpa kedip spinner.
  Future<void> sync() async {
    final current = state.valueOrNull;
    if (current == null) return;
    try {
      final repo = ref.read(ticketRepositoryProvider);
      final ticket = await repo.fetchTicket(arg);
      final messages = await repo.fetchMessages(arg);
      final latest = state.valueOrNull;
      if (latest == null) return;
      final samaPesan = latest.messages.length == messages.length &&
          (messages.isEmpty || latest.messages.last.id == messages.last.id);
      if (samaPesan && latest.ticket.status == ticket.status &&
          latest.ticket.currentPegawai?.id == ticket.currentPegawai?.id) {
        return;
      }
      state = AsyncData(TicketDetailState(ticket: ticket, messages: messages));
    } catch (_) {
      // biarkan data terakhir bila jaringan sedang bermasalah
    }
  }

  Future<void> sendMessage(String text, {String? lampiran}) async {
    final id = arg;
    final repo = ref.read(ticketRepositoryProvider);
    final message = await repo.sendMessage(
      id,
      senderType: 'pegawai',
      isiPesan: text,
      lampiran: lampiran,
    );
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(
        current.copyWith(messages: [...current.messages, message]),
      );
    }
  }

  Future<void> takeOver() async {
    final id = arg;
    final repo = ref.read(ticketRepositoryProvider);
    final ticket = await repo.takeOver(id);
    _updateTicket(ticket);
  }

  Future<void> transfer({
    required int toTimId,
    required int kategoriId,
    String? alasan,
  }) async {
    final id = arg;
    final repo = ref.read(ticketRepositoryProvider);
    final ticket = await repo.transfer(
      id,
      toTimId: toTimId,
      kategoriId: kategoriId,
      alasan: alasan,
    );
    _updateTicket(ticket);
  }

  Future<void> close() async {
    final id = arg;
    final repo = ref.read(ticketRepositoryProvider);
    final ticket = await repo.closeTicket(id);
    _updateTicket(ticket);
  }

  Future<void> returnToUnassigned() async {
    final id = arg;
    final repo = ref.read(ticketRepositoryProvider);
    final ticket = await repo.returnToUnassigned(id);
    _updateTicket(ticket);
  }

  void _updateTicket(Ticket ticket) {
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(current.copyWith(ticket: ticket));
    }
  }

  void appendMessage(Message message) {
    final current = state.valueOrNull;
    if (current == null) return;
    final exists = current.messages.any((m) => m.id == message.id);
    if (exists) return;
    state = AsyncData(
      current.copyWith(messages: [...current.messages, message]),
    );
  }

  void applyRealtimeTicket(Map<String, dynamic>? json) {
    final current = state.valueOrNull;
    if (current == null || json == null) return;
    final old = current.ticket;
    final updated = Ticket(
      id: json['id'] as int? ?? old.id,
      nomorTiket: json['nomor_tiket']?.toString() ?? old.nomorTiket,
      namaPemohon: old.namaPemohon,
      nip: old.nip,
      jabatan: old.jabatan,
      opd: old.opd,
      kabupatenKota: old.kabupatenKota,
      nomorHp: old.nomorHp,
      email: old.email,
      kategori: old.kategori,
      currentTim: Tim.fromJson(json['current_tim'] as Map<String, dynamic>?),
      currentPegawai: json['current_pegawai'] != null
          ? PegawaiRef(
              id:
                  (json['current_pegawai'] as Map<String, dynamic>)['id']
                      as int?,
              nama: (json['current_pegawai'] as Map<String, dynamic>)['nama']
                  ?.toString(),
            )
          : null,
      status: json['status']?.toString() ?? old.status,
      closedAt: json['closed_at'] != null
          ? DateTime.tryParse(json['closed_at'].toString())
          : old.closedAt,
      createdAt: old.createdAt,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : old.updatedAt,
    );
    state = AsyncData(current.copyWith(ticket: updated));
  }
}

final ticketDetailControllerProvider =
    AsyncNotifierProvider.family<
      TicketDetailController,
      TicketDetailState,
      int
    >(TicketDetailController.new);
