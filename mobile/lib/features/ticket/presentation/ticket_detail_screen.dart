import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/realtime/realtime_providers.dart';
import '../../../core/realtime/realtime_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/dialog_buttons.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_error_view.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/providers/auth_providers.dart';
import '../models/ticket_models.dart';
import '../providers/ticket_counts_provider.dart';
import '../providers/ticket_detail_provider.dart';
import '../providers/ticket_providers.dart';
import 'case_details_screen.dart';
import 'chat_widgets.dart';

class TicketDetailScreen extends ConsumerStatefulWidget {
  const TicketDetailScreen({super.key, required this.ticketId});

  final int ticketId;

  @override
  ConsumerState<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends ConsumerState<TicketDetailScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;
  bool _uploading = false;
  bool _sentFlash = false;
  bool _didInitialScroll = false;
  Timer? _sentTimer;
  String? _pendingName;
  String? _pendingPath;
  StreamSubscription<RealtimeEvent>? _realtimeSub;
  RealtimeService? _realtimeService;

  @override
  void initState() {
    super.initState();
    _setupRealtime();
    // Chat disegarkan oleh event websocket (MessageCreated/TicketUpdated).
    // Tandai tiket ini sudah pernah dibuka (untuk logika warna setelah dibaca)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(readTicketIdsProvider.notifier)
          .update((s) => {...s, widget.ticketId});
    });
  }

  void _setupRealtime() {
    final service = ref.read(realtimeServiceProvider);
    _realtimeService = service;
    service.subscribe('private-ticket.${widget.ticketId}');
    _realtimeSub = service.events
        .where((e) => e.channel == 'private-ticket.${widget.ticketId}')
        .listen(_onRealtimeEvent);
  }

  void _onRealtimeEvent(RealtimeEvent event) {
    if (!mounted) return;
    if (event.isMessageCreated) {
      final raw = event.data['message'];
      if (raw is Map<String, dynamic>) {
        ref
            .read(ticketDetailControllerProvider(widget.ticketId).notifier)
            .appendMessage(_messageFromPayload(raw));
        _scrollToBottom();
      }
    } else if (event.isTicketUpdated) {
      final raw = event.data['ticket'];
      if (raw is Map<String, dynamic>) {
        ref
            .read(ticketDetailControllerProvider(widget.ticketId).notifier)
            .applyRealtimeTicket(raw);
      }
    }
  }

  Message _messageFromPayload(Map<String, dynamic> raw) {
    final pegawaiRaw = raw['pegawai'] as Map<String, dynamic>?;
    return Message(
      id: raw['id'] as int? ?? 0,
      ticketId: raw['ticket_id'] as int? ?? widget.ticketId,
      senderType: raw['sender_type']?.toString() ?? '',
      pegawai: pegawaiRaw != null
          ? PegawaiRef(
              id: pegawaiRaw['id'] as int?,
              nama:
                  pegawaiRaw['nama']?.toString() ??
                  pegawaiRaw['name']?.toString(),
            )
          : null,
      isiPesan: raw['isi_pesan']?.toString() ?? '',
      lampiran: raw['lampiran']?.toString(),
      createdAt: DateTime.tryParse(raw['created_at']?.toString() ?? ''),
      deliveredAt: DateTime.tryParse(raw['delivered_at']?.toString() ?? ''),
      readAt: DateTime.tryParse(raw['read_at']?.toString() ?? ''),
    );
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    _sentTimer?.cancel();
    // Jangan pakai ref di dispose (Riverpod melempar StateError bila widget
    // sudah dilepas) — pakai instance service yang sudah disimpan.
    _realtimeService?.unsubscribe('private-ticket.${widget.ticketId}');
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _messageController.text.trim();
    if ((text.isEmpty && _pendingPath == null) || _sending) return;
    setState(() => _sending = true);
    try {
      String? lampiran;
      if (_pendingPath != null) {
        setState(() => _uploading = true);
        lampiran = await ref
            .read(ticketRepositoryProvider)
            .uploadAttachment(
              filePath: _pendingPath!,
              fileName: _pendingName ?? 'lampiran',
            );
        setState(() => _uploading = false);
      }
      await ref
          .read(ticketDetailControllerProvider(widget.ticketId).notifier)
          .sendMessage(text, lampiran: lampiran);
      _messageController.clear();
      setState(() {
        _pendingName = null;
        _pendingPath = null;
        _sentFlash = true;
      });
      _sentTimer?.cancel();
      _sentTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _sentFlash = false);
      });
      _scrollToBottom();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickAttachment() async {
    final action = await showModalBottomSheet<_AttachAction>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Lampirkan',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 12),
            _AttachOption(
              icon: Icons.photo_camera_outlined,
              color: AppColors.primary,
              label: 'Kamera',
              subtitle: 'Ambil foto langsung dari kamera',
              onTap: () => Navigator.pop(context, _AttachAction.camera),
            ),
            _AttachOption(
              icon: Icons.photo_library_outlined,
              color: const Color(0xFF1E88E5),
              label: 'Galeri / Foto',
              subtitle: 'Pilih foto dari galeri perangkat',
              onTap: () => Navigator.pop(context, _AttachAction.gallery),
            ),
            _AttachOption(
              icon: Icons.folder_outlined,
              color: const Color(0xFFF57C00),
              label: 'Berkas',
              subtitle: 'Pilih file dokumen atau lainnya',
              onTap: () => Navigator.pop(context, _AttachAction.file),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (action == null) return;

    switch (action) {
      case _AttachAction.camera:
        await _pickFromCamera();
      case _AttachAction.gallery:
        await _pickFromGallery();
      case _AttachAction.file:
        await _pickFromFile();
    }
  }

  Future<void> _pickFromCamera() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _pendingName = picked.name;
        _pendingPath = picked.path;
      });
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengambil foto dari kamera')),
        );
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _pendingName = picked.name;
        _pendingPath = picked.path;
      });
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memilih foto dari galeri')),
        );
      }
    }
  }

  Future<void> _pickFromFile() async {
    final result = await FilePicker.pickFiles();
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.path == null) return;
    setState(() {
      _pendingName = file.name;
      _pendingPath = file.path;
    });
  }

  Future<void> _takeOver() async {
    final state = ref.read(ticketDetailControllerProvider(widget.ticketId));
    final ticket = state.valueOrNull?.ticket;
    if (ticket == null) return;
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
      // Segarkan daftar, badge, dan ringkasan tanpa meninggalkan halaman chat.
      ref.invalidate(ticketListControllerProvider);
      ref.invalidate(archiveControllerProvider);
      ref.read(ticketCountsControllerProvider.notifier).refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aduan berhasil diambil. Silakan lanjut membalas chat.'),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _close() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tutup Aduan'),
        content: const Text('Tutup aduan ini?'),
        actions: [
          const BatalButton(),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.statusSelesai,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
              shape: const StadiumBorder(),
            ),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(ticketDetailControllerProvider(widget.ticketId).notifier)
          .close();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Aduan ditutup')));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }


  void _showTransferDialog() {
    final state = ref.read(ticketDetailControllerProvider(widget.ticketId));
    final ticket = state.valueOrNull?.ticket;
    if (ticket == null) return;

    final alasanController = TextEditingController();
    List<Bidang>? bidangList;
    List<Category>? layananList;
    Bidang? selectedBidang;
    Category? selectedLayanan;
    bool loading = true;

    // Preselect current layanan if any
    final currentLayananId = ticket.kategori?.id;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          if (bidangList == null && loading) {
            Future.wait([
              ref.read(ticketRepositoryProvider).fetchBidang(),
              ref.read(ticketRepositoryProvider).fetchCategories(),
            ]).then((results) {
              if (!dialogContext.mounted) return;
              final bidangs = results[0] as List<Bidang>;
              final layanans = results[1] as List<Category>;
              Category? pre;
              if (currentLayananId != null) {
                for (final l in layanans) {
                  if (l.id == currentLayananId) {
                    pre = l;
                    break;
                  }
                }
              }
              setDialogState(() {
                bidangList = bidangs;
                layananList = layanans;
                selectedLayanan = pre;
                loading = false;
              });
            }).catchError((_) {
              if (dialogContext.mounted) setDialogState(() => loading = false);
            });
          }

          return AlertDialog(
            title: const Text('Oper Aduan'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ubah Layanan *',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    if (loading)
                      const LinearProgressIndicator()
                    else
                      DropdownButtonFormField<Category>(
                        initialValue: selectedLayanan,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'Pilih layanan',
                        ),
                        items: (layananList ?? [])
                            .map((l) => DropdownMenuItem(
                                  value: l,
                                  child: Text(l.namaKategori ?? '-', overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) => setDialogState(() => selectedLayanan = v),
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'Bidang Tujuan *',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    if (loading)
                      const LinearProgressIndicator()
                    else
                      DropdownButtonFormField<Bidang>(
                        initialValue: selectedBidang,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'Pilih bidang tujuan',
                        ),
                        items: (bidangList ?? [])
                            .map((b) => DropdownMenuItem(
                                  value: b,
                                  child: Text(b.namaBidang ?? '-', overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) => setDialogState(() => selectedBidang = v),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: alasanController,
                      decoration: const InputDecoration(
                        labelText: 'Alasan Oper (opsional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '* Layanan dan Bidang Tujuan wajib dipilih.',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              BatalButton(onPressed: () => Navigator.pop(dialogContext)),
              FilledButton(
                onPressed: () {
                  if (selectedLayanan == null || selectedLayanan!.id == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Layanan wajib dipilih')),
                    );
                    return;
                  }
                  if (selectedBidang == null || selectedBidang!.id == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Bidang tujuan wajib dipilih')),
                    );
                    return;
                  }
                  final bidangNama = selectedBidang!.namaBidang ?? '-';
                  final bidangId = selectedBidang!.id!;
                  final layananId = selectedLayanan!.id!;
                  final alasan = alasanController.text.trim();
                  Navigator.pop(dialogContext);
                  _confirmTransfer(
                    bidangNama: bidangNama,
                    alasan: alasan,
                    onConfirm: () async {
                      try {
                        await ref
                            .read(ticketDetailControllerProvider(widget.ticketId).notifier)
                            .transfer(toTimId: bidangId, kategoriId: layananId, alasan: alasan);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Oper aduan berhasil')),
                          );
                        }
                      } on ApiException catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(e.message)));
                        }
                      }
                    },
                  );
                },
                child: const Text('Oper'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmTransfer({
    required String bidangNama,
    String? alasan,
    required VoidCallback onConfirm,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Oper Aduan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Anda yakin ingin mengoper aduan ini ke $bidangNama?'),
            if (alasan != null && alasan.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Alasan: $alasan',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ],
        ),
        actions: [
          BatalButton(onPressed: () => Navigator.pop(ctx)),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm();
            },
            child: const Text('Ya, Oper'),
          ),
        ],
      ),
    );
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
                'Detail Aduan',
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
                    onTakeOver: _takeOver,
                    onClose: _close,
                    onTransfer: _showTransferDialog,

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
          if (data.messages.isNotEmpty && !_didInitialScroll) {
            _didInitialScroll = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _scrollToBottom();
            });
          }
          final currentUser = ref.watch(authControllerProvider).valueOrNull;
          final readOnly = currentUser?.isSuperAdmin ?? false;
          final isMine =
              ticket.currentPegawai?.id != null &&
              ticket.currentPegawai!.id == currentUser?.id;
          final needsTakeOver =
              !ticket.isClosed && ticket.currentPegawai == null;
          final handledByOther =
              !ticket.isClosed && !needsTakeOver && !isMine;

          return Column(
            children: [
              _ChatTicketStrip(
                ticket: ticket,
                showActions: isMine,
                canEdit: !ticket.isClosed && !readOnly,
                onTransfer: _showTransferDialog,
                onClose: _close,
              ),
              Expanded(
                child: ChatTimeline(
                  ticket: ticket,
                  messages: data.messages,
                  controller: _scrollController,
                ),
              ),
              if (readOnly)
                const ChatFooterNotice(
                  text:
                      'Mode lihat saja — akun Super Admin tidak dapat mengambil alih, mengoper, membalas, atau menutup aduan.',
                )
              else if (ticket.isClosed)
                const ChatFooterNotice(
                  text:
                      'Tiket ini sudah berstatus selesai. Percakapan chat telah diarsipkan.',
                )
              else if (needsTakeOver)
                ChatFooterNotice(
                  text:
                      'Tiket ini masih berstatus Menunggu di antrean umum. Ambil tiket terlebih dahulu untuk dapat membalas ke WhatsApp pemohon.',
                  actionLabel: 'Ambil Alih Aduan',
                  onAction: _takeOver,
                )
              else if (handledByOther)
                ChatFooterNotice(
                  text:
                      'Sedang ditangani oleh ${ticket.currentPegawai?.nama ?? 'petugas lain'}. Mode pemantauan (Read-Only), hanya penanggung jawab yang dapat membalas pesan.',
                )
              else
                _MessageInputBar(
                  controller: _messageController,
                  sending: _sending || _uploading,
                  statusText: _sending
                      ? 'Mengirim...'
                      : (_sentFlash ? '✓ Terkirim' : null),
                  pendingName: _pendingName,
                  uploading: _uploading,
                  onAttach: _pickAttachment,
                  onClearAttachment: _pendingName == null
                      ? null
                      : () => setState(() {
                          _pendingName = null;
                          _pendingPath = null;
                        }),
                  onSend: _send,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ChatTicketStrip extends StatelessWidget {
  const _ChatTicketStrip({
    required this.ticket,
    required this.showActions,
    required this.canEdit,
    required this.onTransfer,
    required this.onClose,
  });

  final Ticket ticket;
  final bool showActions;
  final bool canEdit;
  final VoidCallback onTransfer;
  final VoidCallback onClose;


  @override
  Widget build(BuildContext context) {
    return Container(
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
                style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
          if (canEdit && showActions) ...[
            const SizedBox(height: 10),
            _ActionBar(
              onTransfer: onTransfer,
              onClose: onClose,
            ),
          ],
        ],
      ),
    );
  }
}

/// Kolom aksi tiket: Oper/Tutup hanya muncul setelah aduan diambil petugas.
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.onTransfer,
    required this.onClose,
  });

  final VoidCallback onTransfer;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _ActionTile(
              icon: Icons.swap_horiz_rounded,
              label: 'Oper Aduan',
              caption: 'Alihkan ke petugas lain',
              color: AppColors.statusMenunggu,
              onTap: onTransfer,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _ActionTile(
              icon: Icons.check_circle_outline_rounded,
              label: 'Tutup Aduan',
              caption: 'Tandai selesai',
              color: AppColors.statusSelesai,
              onTap: onClose,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.caption,
  });

  final IconData icon;
  final String label;
  final String? caption;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          border: Border.all(color: color.withValues(alpha: 0.28)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (caption != null) ...[
              const SizedBox(height: 2),
              Text(
                caption!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: color.withValues(alpha: 0.85),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum _AttachAction { camera, gallery, file }

class _AttachOption extends StatelessWidget {
  const _AttachOption({
    required this.icon,
    required this.color,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(icon, color: color),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
      ),
      onTap: onTap,
    );
  }
}

class _MessageInputBar extends StatelessWidget {
  const _MessageInputBar({
    required this.controller,
    required this.sending,
    required this.statusText,
    required this.pendingName,
    required this.uploading,
    required this.onAttach,
    required this.onClearAttachment,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final String? statusText;
  final String? pendingName;
  final bool uploading;
  final VoidCallback onAttach;
  final VoidCallback? onClearAttachment;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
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
          mainAxisSize: MainAxisSize.min,
          children: [
            if (statusText != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (sending) ...[
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      statusText!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: sending
                            ? Colors.grey.shade600
                            : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            if (pendingName != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(
                      uploading ? Icons.hourglass_top : Icons.attach_file,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        pendingName!,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    if (onClearAttachment != null)
                      InkWell(
                        onTap: onClearAttachment,
                        child: const Icon(Icons.close, size: 16),
                      ),
                  ],
                ),
              ),
            Row(
              children: [
                IconButton(
                  onPressed: sending ? null : onAttach,
                  icon: const Icon(Icons.image_outlined, size: 26),
                  tooltip: 'Lampirkan foto / berkas',
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend(),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      height: 1.4,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Ketik pesan balasan (atau kirim foto)...',
                      hintStyle: const TextStyle(
                        color: AppColors.textTertiary,
                        fontSize: 14,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.outline),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.outline),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.4,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                FilledButton.icon(
                  onPressed: sending ? null : onSend,
                  icon: sending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const FaIcon(FontAwesomeIcons.paperPlane, size: 14),
                  label: const Text('KIRIM'),
                  style: FilledButton.styleFrom(
                    backgroundColor: ChatPalette.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

