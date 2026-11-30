import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/dialog_buttons.dart';
import '../../../core/utils/date_formatter.dart';
import '../providers/ticket_providers.dart';
import '../../../shared/widgets/app_error_view.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/ticket_models.dart';
import '../providers/ticket_detail_provider.dart';
import 'case_details_screen.dart';
import 'chat_widgets.dart';

class UnassignedDetailScreen extends ConsumerStatefulWidget {
  const UnassignedDetailScreen({super.key, required this.ticketId});

  final int ticketId;

  @override
  ConsumerState<UnassignedDetailScreen> createState() =>
      _UnassignedDetailScreenState();
}

class _UnassignedDetailScreenState
    extends ConsumerState<UnassignedDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(readTicketIdsProvider.notifier)
          .update((s) => {...s, widget.ticketId});
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ticketDetailControllerProvider(widget.ticketId));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        leadingWidth: 120,
        leading: state.valueOrNull == null
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BackButton(color: Colors.white),
                  CustomerAvatar(nama: state.valueOrNull!.ticket.namaPemohon),
                ],
              ),
        title: state.valueOrNull == null
            ? const Text(
                'Aduan Belum Ditugaskan',
                style: TextStyle(color: Colors.white),
              )
            : WhatsAppHeader(
                nama: state.valueOrNull!.ticket.namaPemohon,
                nomor: state.valueOrNull!.ticket.nomorHp,
              ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
            tooltip: 'Detail Aduan',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CaseDetailsScreen(ticketId: widget.ticketId),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => ref
                .read(ticketDetailControllerProvider(widget.ticketId).notifier)
                .refresh(),
          ),
        ],
      ),
      body: state.when(
        loading: () => const AppLogoLoader(
          label: 'Memuat percakapan...',
          logoWidthFactor: 0.14,
          logoMinWidth: 44,
          logoMaxWidth: 80,
        ),
        error: (error, _) => AppErrorView(
          message: error.toString(),
          onRetry: () => ref
              .read(ticketDetailControllerProvider(widget.ticketId).notifier)
              .refresh(),
        ),
        data: (data) {
          final ticket = data.ticket;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    _TicketInfoCard(ticket: ticket),
                    const SizedBox(height: 16),
                    Text(
                      'Percakapan',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    if (data.messages.isEmpty) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFDBEAFE)),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.smart_toy_rounded,
                              size: 16,
                              color: Color(0xFF2563EB),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Chat simulasi — dari awal sampai pilih kategori (6 pesan)',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF2563EB),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ..._dummyChat(ticket).map((m) => ChatBubble(message: m)),
                    ] else
                      ...data.messages.map((m) => ChatBubble(message: m)),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Anda masih bisa mengambil alih dan menugaskan diri anda untuk aduan ini',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: () => _takeOver(ticket),
                          icon: const Icon(Icons.person_add_outlined, size: 22),
                          label: const Text(
                            'Ambil Alih Aduan',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _takeOver(Ticket ticket) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ambil Alih Aduan'),
        content: Text(
          'Ambil aduan ${ticket.nomorTiket} dan mulai menanganinya?',
        ),
        actions: [
          const BatalButton(),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ambil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(ticketDetailControllerProvider(widget.ticketId).notifier)
          .takeOver();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Berhasil mengambil alih')),
        );
        Navigator.pop(context, true);
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }
}

class _TicketInfoCard extends StatelessWidget {
  const _TicketInfoCard({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    ticket.nomorTiket,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                StatusBadge(status: ticket.status),
              ],
            ),
            const SizedBox(height: 12),
            _row(Icons.person, ticket.namaPemohon),
            if (ticket.jabatan != null && ticket.jabatan!.isNotEmpty)
              _row(Icons.work_outline, ticket.jabatan!),
            if (ticket.nip != null && ticket.nip!.isNotEmpty)
              _row(Icons.badge_outlined, ticket.nip!),
            _row(
              Icons.account_balance_outlined,
              '${ticket.opd} - ${ticket.kabupatenKota}',
            ),
            _row(Icons.phone_outlined, ticket.nomorHp),
            if (ticket.email != null && ticket.email!.isNotEmpty)
              _row(Icons.email_outlined, ticket.email!),
            const Divider(height: 20),
            _row(
              Icons.category_outlined,
              ticket.kategori?.namaKategori ?? 'Belum dikategorikan',
            ),
            _row(Icons.groups_outlined, ticket.currentTim?.namaTim ?? '-'),
            _row(Icons.schedule, DateFormatter.full(ticket.createdAt)),
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: Colors.grey.shade500),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
        ],
      ),
    );
  }
}

List<Message> _dummyChat(Ticket ticket) {
  final now = DateTime.now();
  final nama = ticket.namaPemohon.split(' ').first;
  final kategori = ticket.kategori?.namaKategori ?? 'Aduan';
  return [
    Message(
      id: 1,
      ticketId: ticket.id,
      senderType: 'sistem',
      isiPesan:
          'Halo $nama, selamat datang di PINTAS. Silakan kirimkan data diri Anda dengan format:\nNama | NIP | Jabatan | OPD | Kota | Email',
      createdAt: now.subtract(const Duration(minutes: 12)),
    ),
    Message(
      id: 2,
      ticketId: ticket.id,
      senderType: 'pengguna',
      isiPesan:
          '$nama | ${ticket.nip ?? "-"} | ${ticket.jabatan ?? "-"} | ${ticket.opd} | ${ticket.kabupatenKota} | ${ticket.email ?? "-"}',
      createdAt: now.subtract(const Duration(minutes: 10)),
    ),
    Message(
      id: 3,
      ticketId: ticket.id,
      senderType: 'sistem',
      isiPesan: 'Terima kasih. Silakan pilih layanan:\n1. Reset Password\n2. Gangguan Jaringan\n3. Kendala Aplikasi\nKetik angka pilihan.',
      createdAt: now.subtract(const Duration(minutes: 8)),
    ),
    Message(
      id: 4,
      ticketId: ticket.id,
      senderType: 'pengguna',
      isiPesan: '1',
      createdAt: now.subtract(const Duration(minutes: 7)),
    ),
    Message(
      id: 5,
      ticketId: ticket.id,
      senderType: 'sistem',
      isiPesan:
          'Anda memilih: $kategori. Aduan Anda akan diteruskan ke ${ticket.currentTim?.namaTim ?? "Tim terkait"}. Silakan jelaskan masalah Anda.',
      createdAt: now.subtract(const Duration(minutes: 6)),
    ),
    Message(
      id: 6,
      ticketId: ticket.id,
      senderType: 'pengguna',
      isiPesan:
          'Saya ingin bantuan terkait $kategori, tidak bisa login, mohon dibantu secepatnya.',
      createdAt: now.subtract(const Duration(minutes: 5)),
    ),
  ];
}
