import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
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
  Timer? _pollTimer;
  String? _pendingName;
  String? _pendingPath;
  StreamSubscription<RealtimeEvent>? _realtimeSub;
  RealtimeService? _realtimeService;

  @override
  void initState() {
    super.initState();
    _setupRealtime();
    // Jaring pengaman bila websocket realtime tidak aktif: pesan baru dari
    // pengadu tetap masuk tanpa perlu menarik-refresh halaman chat.
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _poll());
    // Chat juga disegarkan oleh event websocket (MessageCreated/TicketUpdated).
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

  Future<void> _poll() async {
    if (!mounted) return;
    final controller = ref.read(
      ticketDetailControllerProvider(widget.ticketId).notifier,
    );
    final before = ref
        .read(ticketDetailControllerProvider(widget.ticketId))
        .valueOrNull
        ?.messages
        .length;
    await controller.sync();
    if (!mounted) return;
    final after = ref
        .read(ticketDetailControllerProvider(widget.ticketId))
        .valueOrNull
        ?.messages
        .length;
    if (before != null && after != null && after > before) {
      _scrollToBottom();
    }
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    _sentTimer?.cancel();
    _pollTimer?.cancel();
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
    Bidang? selectedBidang;
    BidangDetail? selectedBidangDetail;
    BidangTim? selectedTim;
    PegawaiRef? selectedPegawai;
    bool loadingBidang = true;
    bool loadingDetail = false;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          if (bidangList == null && loadingBidang) {
            ref
                .read(ticketRepositoryProvider)
                .fetchBidang()
                .then((list) {
                  if (dialogContext.mounted) {
                    setDialogState(() {
                      bidangList = list;
                      loadingBidang = false;
                    });
                  }
                })
                .catchError((e) {
                  if (dialogContext.mounted) {
                    setDialogState(() => loadingBidang = false);
                  }
                });
          }

          void onBidangChanged(Bidang? value) {
            setDialogState(() {
              selectedBidang = value;
              selectedTim = null;
              selectedPegawai = null;
              selectedBidangDetail = null;
              if (value != null && value.id != null) {
                loadingDetail = true;
                ref
                    .read(ticketRepositoryProvider)
                    .fetchBidangDetail(value.id!)
                    .then((detail) {
                      if (dialogContext.mounted) {
                        setDialogState(() {
                          selectedBidangDetail = detail;
                          loadingDetail = false;
                        });
                      }
                    })
                    .catchError((e) {
                      if (dialogContext.mounted) {
                        setDialogState(() => loadingDetail = false);
                      }
                    });
              }
            });
          }

          final timList = selectedBidangDetail?.tims ?? [];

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
                      'Bidang',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (loadingBidang)
                      const LinearProgressIndicator()
                    else
                      DropdownButtonFormField<Bidang>(
                        initialValue: selectedBidang,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'Pilih bidang',
                        ),
                        items: (bidangList ?? [])
                            .map(
                              (b) => DropdownMenuItem(
                                value: b,
                                child: Text(
                                  b.namaBidang ?? '-',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: onBidangChanged,
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'Tim Tujuan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (loadingDetail)
                      const LinearProgressIndicator()
                    else
                      DropdownButtonFormField<BidangTim>(
                        initialValue: selectedTim,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'Pilih tim tujuan',
                        ),
                        items: timList
                            .map(
                              (t) => DropdownMenuItem(
                                value: t,
                                child: Text(
                                  t.namaTim ?? '-',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setDialogState(() {
                          selectedTim = value;
                          selectedPegawai = null;
                        }),
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'Petugas Tujuan (opsional)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<PegawaiRef>(
                      initialValue: selectedPegawai,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Pilih petugas (opsional)',
                      ),
                      items: (selectedTim?.anggota ?? [])
                          .map(
                            (p) => DropdownMenuItem(
                              value: p,
                              child: Text(
                                p.nama ?? '-',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => selectedPegawai = value),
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
                      'Tim tujuan wajib dipilih. Petugas dapat dipilih opsional dari tim tersebut.\nOper ke bidang lain tidak menambah SLA baru — SLA 30 menit hanya berlaku saat Front Desk menugaskan aduan pertama kali.',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              BatalButton(onPressed: () => Navigator.pop(context)),
              FilledButton(
                onPressed: () {
                  if (selectedTim == null || selectedTim!.id == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tim tujuan wajib dipilih')),
                    );
                    return;
                  }
                  Navigator.pop(context);
                  _confirmTransfer(
                    timNama: selectedTim!.namaTim ?? '-',
                    bidangNama: selectedBidang?.namaBidang ?? '-',
                    pegawaiNama: selectedPegawai?.nama,
                    alasan: alasanController.text.trim(),
                    onConfirm: () async {
                      try {
                        await ref
                            .read(
                              ticketDetailControllerProvider(widget.ticketId)
                                  .notifier,
                            )
                            .transfer(
                              toTimId: selectedTim!.id!,
                              toPegawaiId: selectedPegawai?.id,
                              alasan: alasanController.text.trim(),
                            );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Oper aduan berhasil'),
                            ),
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
    required String timNama,
    required String bidangNama,
    String? pegawaiNama,
    String? alasan,
    required VoidCallback onConfirm,
  }) {
    final target = pegawaiNama != null
        ? '$pegawaiNama (Tim $timNama, $bidangNama)'
        : 'Tim $timNama ($bidangNama)';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Oper Aduan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Anda yakin ingin mengoper aduan ini ke $target?'),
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
            ? const Text('Detail Aduan', style: TextStyle(color: Colors.white))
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
          if (data.messages.isNotEmpty && !_didInitialScroll) {
            _didInitialScroll = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _scrollToBottom();
            });
          }
          final needsTakeOver =
              !ticket.isClosed && ticket.currentPegawai == null;
          final readOnly =
              ref.watch(authControllerProvider).valueOrNull?.isSuperAdmin ??
              false;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12),
                  children: [
                    _TicketInfoCard(ticket: ticket),
                    if (!ticket.isClosed && !readOnly) ...[
                      const SizedBox(height: 12),
                      _ActionBar(
                        onTransfer: _showTransferDialog,
                        onClose: _close,
                      ),
                    ],
                    if (readOnly)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: _ReadOnlyNotice(),
                      ),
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
              if (readOnly)
                const _ReadOnlyBar()
              else if (needsTakeOver)
                _TakeOverBar(onTap: _takeOver)
              else
                _MessageInputBar(
                  controller: _messageController,
                  sending: _sending || _uploading,
                  statusText: _sending
                      ? 'Mengirim...'
                      : (_sentFlash ? '✓ Terkirim' : null),
                  enabled: !ticket.isClosed,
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
            _row(
              Icons.person_pin,
              ticket.currentPegawai?.nama ?? 'Belum ada pegawai',
            ),
            _row(Icons.schedule, DateFormatter.full(ticket.createdAt)),
            if (ticket.isClosed)
              _row(
                Icons.check_circle,
                'Ditutup ${DateFormatter.full(ticket.closedAt)}',
              ),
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

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.onTransfer, required this.onClose});

  final VoidCallback onTransfer;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _actionButton(
            context,
            icon: Icons.swap_horiz,
            label: 'Oper',
            color: AppColors.statusMenunggu,
            onTap: onTransfer,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _actionButton(
            context,
            icon: Icons.check,
            label: 'Tutup Aduan',
            color: AppColors.statusSelesai,
            onTap: onClose,
          ),
        ),
      ],
    );
  }

  Widget _actionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Ink(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _AttachAction { camera, gallery, file }

/// Penanda bahwa Super Admin hanya bisa melihat aduan.
class _ReadOnlyNotice extends StatelessWidget {
  const _ReadOnlyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(Icons.visibility_outlined, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mode lihat saja — akun Super Admin tidak dapat mengambil alih, mengoper, membalas, atau menutup aduan.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyBar extends StatelessWidget {
  const _ReadOnlyBar();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(14),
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
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 18, color: Colors.grey.shade600),
            const SizedBox(width: 8),
            Text(
              'Hanya dapat melihat percakapan',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TakeOverBar extends StatelessWidget {
  const _TakeOverBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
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
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Anda masih bisa mengambil alih dan menugaskan diri anda untuk aduan ini',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.person_add_outlined, size: 22),
                label: const Text(
                  'Ambil Alih Aduan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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
    );
  }
}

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
    required this.enabled,
    required this.statusText,
    required this.pendingName,
    required this.uploading,
    required this.onAttach,
    required this.onClearAttachment,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final bool enabled;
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
                  onPressed: enabled && !sending ? onAttach : null,
                  icon: const Icon(Icons.add_circle_outline, size: 28),
                  tooltip: 'Lampirkan berkas',
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    enabled: enabled,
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
                      hintText: enabled
                          ? 'Ketik pesan...'
                          : 'Aduan telah ditutup',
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
                IconButton.filled(
                  onPressed: sending || !enabled ? null : onSend,
                  icon: sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send),
                  color: Colors.white,
                ),
              ],
            ),
          ],
        ),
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
