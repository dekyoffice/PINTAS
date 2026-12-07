import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/api/api_exception.dart';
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
        backgroundColor: ChatPalette.header,
        foregroundColor: const Color(0xFF0F172A),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        leadingWidth: 120,
        leading: state.valueOrNull == null
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BackButton(color: Color(0xFF334155)),
                  CustomerAvatar(nama: state.valueOrNull!.ticket.namaPemohon),
                ],
              ),
        title: state.valueOrNull == null
            ? const Text(
                'Aduan Belum Ditugaskan',
                style: TextStyle(color: Color(0xFF0F172A)),
              )
            : WhatsAppHeader(
                nama: state.valueOrNull!.ticket.namaPemohon,
                nomor: state.valueOrNull!.ticket.nomorHp,
              ),
        actions: [
          if (state.valueOrNull != null)
            IconButton(
              icon: const FaIcon(
                FontAwesomeIcons.whatsapp,
                size: 18,
                color: ChatPalette.green,
              ),
              tooltip: 'Buka di WhatsApp',
              onPressed: () async {
                try {
                  await openWhatsAppChat(
                    state.valueOrNull!.ticket.nomorHp,
                  );
                } catch (_) {}
              },
            ),
          IconButton(
            icon: const Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF475569),
            ),
            tooltip: 'Detail Aduan',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CaseDetailsScreen(
                    ticketId: widget.ticketId,
                    onTakeOver: () {
                      final t = ref
                          .read(ticketDetailControllerProvider(widget.ticketId))
                          .valueOrNull
                          ?.ticket;
                      if (t != null) _takeOver(t);
                    },
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF475569)),
            tooltip: 'Muat ulang pesan',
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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          ticket.nomorTiket,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(status: ticket.status),
                        const Spacer(),
                        Text(
                          DateFormatter.full(ticket.createdAt),
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),

                  ],
                ),
              ),
              Expanded(
                child: ChatTimeline(ticket: ticket, messages: data.messages),
              ),
              ChatFooterNotice(
                text:
                    'Tiket ini masih berstatus Menunggu di antrean umum. Ambil tiket terlebih dahulu untuk dapat membalas ke WhatsApp pemohon.',
                actionLabel: 'Ambil Alih Aduan',
                onAction: () => _takeOver(ticket),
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

