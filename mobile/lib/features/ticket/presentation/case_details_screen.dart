import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_error_view.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../../shared/widgets/dialog_buttons.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../admin/models/admin_models.dart';
import '../../admin/providers/admin_providers.dart';
import '../../auth/providers/auth_providers.dart';
import '../models/ticket_models.dart';
import '../providers/ticket_detail_provider.dart';
import '../providers/ticket_providers.dart';
import 'chat_widgets.dart';
import 'layanan_picker.dart';

/// Detail Aduan — versi mobile dari panel "Informasi & Kontrol Tiket" pada
/// halaman chat website. Isinya: data pemohon, keluhan awal, layanan & petugas,
/// lampiran foto, aktivitas, dan kontrol tiket di bagian bawah.
class CaseDetailsScreen extends ConsumerStatefulWidget {
  const CaseDetailsScreen({
    super.key,
    required this.ticketId,
    this.onTakeOver,
    this.onClose,
    this.onTransfer,
    this.onUbahLayanan,
  });

  final int ticketId;
  final VoidCallback? onTakeOver;
  final VoidCallback? onClose;
  final VoidCallback? onTransfer;
  final VoidCallback? onUbahLayanan;

  @override
  ConsumerState<CaseDetailsScreen> createState() => _CaseDetailsScreenState();
}

class _CaseDetailsScreenState extends ConsumerState<CaseDetailsScreen> {
  Future<List<AdminCategory>>? _categoriesFuture;
  Future<TimDetail>? _timFuture;
  int? _selectedKategoriId;
  bool _savingKategori = false;

  @override
  void initState() {
    super.initState();
    _categoriesFuture = ref.read(adminRepositoryProvider).fetchCategories();
  }

  void _loadTimMembers(int? timId) {
    if (timId == null) {
      setState(() => _timFuture = null);
      return;
    }
    setState(() {
      _timFuture = ref.read(adminRepositoryProvider).fetchTimDetail(timId);
    });
  }

  Future<void> _refreshDetail() async {
    await ref
        .read(ticketDetailControllerProvider(widget.ticketId).notifier)
        .refresh();
    ref.invalidate(ticketListControllerProvider);
    ref.invalidate(archiveControllerProvider);
  }

  void _showSnack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveKategori(Ticket ticket) async {
    final newId = _selectedKategoriId;
    if (newId == null || newId == ticket.kategori?.id || _savingKategori) {
      return;
    }
    setState(() => _savingKategori = true);
    try {
      await ref
          .read(ticketRepositoryProvider)
          .updateTicket(ticket.id, kategoriId: newId);
      await _refreshDetail();
      List<AdminCategory> cats = [];
      try {
        cats = await (_categoriesFuture ??
            ref.read(adminRepositoryProvider).fetchCategories());
      } catch (_) {}
      AdminCategory? cat;
      for (final c in cats) {
        if (c.id == newId) {
          cat = c;
          break;
        }
      }
      _loadTimMembers(cat?.defaultTimId ?? ticket.currentTim?.id);
      if (mounted) _showSnack('Layanan berhasil diganti.');
    } catch (e) {
      if (mounted) _showSnack('Gagal mengganti layanan: $e', error: true);
    } finally {
      if (mounted) setState(() => _savingKategori = false);
    }
  }

  Future<void> _ubahLayanan(Ticket ticket) async {
    if (widget.onUbahLayanan != null) {
      widget.onUbahLayanan!();
      return;
    }
    final id = await showLayananPicker(
      context: context,
      categoriesFuture:
          _categoriesFuture ?? ref.read(adminRepositoryProvider).fetchCategories(),
      selectedId: ticket.kategori?.id,
    );
    if (id == null || !mounted) return;
    setState(() => _selectedKategoriId = id);
    await _saveKategori(ticket);
  }

  Future<void> _showLabelPicker(Ticket ticket) async {
    List<Label> all = [];
    try {
      all = await ref.read(ticketRepositoryProvider).fetchLabels();
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal memuat label: $e', error: true);
      return;
    }
    if (!mounted) return;
    final currentIds = {for (final l in ticket.labels) l.id};
    final selected = Set<int?>.from(currentIds);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Kelola Label'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final l in all)
                    FilterChip(
                      label: Text(l.namaLabel ?? '-'),
                      selected: selected.contains(l.id),
                      selectedColor: l.color.withValues(alpha: 0.18),
                      checkmarkColor: l.color,
                      labelStyle: TextStyle(
                        color: selected.contains(l.id)
                            ? l.color
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      onSelected: (v) => setDialog(() {
                        if (l.id == null) return;
                        if (v) {
                          selected.add(l.id);
                        } else {
                          selected.remove(l.id);
                        }
                      }),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            const BatalButton(),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    try {
      final repo = ref.read(ticketRepositoryProvider);
      final toAttach = selected
          .whereType<int>()
          .where((id) => !currentIds.contains(id))
          .toList();
      final toDetach = currentIds
          .whereType<int>()
          .where((id) => !selected.contains(id))
          .toList();
      if (toAttach.isNotEmpty) await repo.attachLabels(ticket.id, toAttach);
      for (final id in toDetach) {
        await repo.detachLabel(ticket.id, id);
      }
      await _refreshDetail();
      if (mounted) _showSnack('Labels berhasil diperbarui.');
    } catch (e) {
      if (mounted) _showSnack('Gagal menyimpan labels: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ticketDetailControllerProvider(widget.ticketId));

    return Scaffold(
      backgroundColor: ChatPalette.header,
      appBar: AppBar(
        backgroundColor: ChatPalette.header,
        foregroundColor: const Color(0xFF0F172A),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Detail Aduan',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: state.when(
        loading: () => const AppLogoLoader(
          label: 'Memuat detail aduan...',
          logoWidthFactor: 0.14,
          logoMinWidth: 44,
          logoMaxWidth: 80,
        ),
        error: (e, _) => AppErrorView(
          message: e.toString(),
          onRetry: () => ref
              .read(ticketDetailControllerProvider(widget.ticketId).notifier)
              .refresh(),
        ),
        data: (data) {
          final ticket = data.ticket;
          _selectedKategoriId ??= ticket.kategori?.id;
          _timFuture ??= Future(() async {
            int? timId;
            try {
              final cats = await _categoriesFuture;
              if (cats != null) {
                for (final c in cats) {
                  if (c.id == _selectedKategoriId) {
                    timId = c.defaultTimId;
                    break;
                  }
                }
              }
            } catch (_) {}
            timId ??= ticket.currentTim?.id;
            if (timId == null) return Future.error('no-tim');
            return ref.read(adminRepositoryProvider).fetchTimDetail(timId);
          });

          final currentUser = ref.watch(authControllerProvider).valueOrNull;
          final readOnly = currentUser?.isSuperAdmin ?? false;
          final isMine =
              ticket.currentPegawai?.id != null &&
              ticket.currentPegawai!.id == currentUser?.id;
          final needsTakeOver =
              !ticket.isClosed && ticket.currentPegawai == null;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
                  children: [
                    _PanelHeader(ticket: ticket),
                    const SizedBox(height: 10),
                    _PemohonCard(ticket: ticket),
                    const SizedBox(height: 16),
                    _SectionTitle('Keluhan Awal'),
                    const SizedBox(height: 6),
                    _KeluhanCard(keluhan: ticket.keluhan),
                    const SizedBox(height: 16),
                    _SectionTitle('Layanan & Petugas'),
                    const SizedBox(height: 6),
                    _LayananCard(
                      ticket: ticket,
                      categoriesFuture: _categoriesFuture,
                      timFuture: _timFuture,
                      savingKategori: _savingKategori,
                      onUbahLayanan: () => _ubahLayanan(ticket),
                      onKategoriChanged: (id) {
                        setState(() => _selectedKategoriId = id);
                        _saveKategori(ticket);
                      },
                      onManageLabels: () => _showLabelPicker(ticket),
                      onTimReload: () {
                        final id = _selectedKategoriId;
                        if (id != null) {
                          _categoriesFuture
                              ?.then((cats) {
                                for (final c in cats) {
                                  if (c.id == id && mounted) {
                                    _loadTimMembers(
                                      c.defaultTimId ?? ticket.currentTim?.id,
                                    );
                                    break;
                                  }
                                }
                              })
                              .catchError((_) {});
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    _SectionTitle('Lampiran Foto'),
                    const SizedBox(height: 6),
                    _LampiranCard(messages: data.messages),
                    const SizedBox(height: 16),
                    _SectionTitle('Aktivitas & Jejak Audit'),
                    const SizedBox(height: 6),
                    _AktivitasCard(
                      ticket: ticket,
                      messages: data.messages,
                    ),
                  ],
                ),
              ),
              _BottomActions(
                ticket: ticket,
                readOnly: readOnly,
                isMine: isMine,
                needsTakeOver: needsTakeOver,
                onTakeOver: widget.onTakeOver,
                onClose: widget.onClose,
                onTransfer: widget.onTransfer,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PanelHeader extends StatelessWidget {
  const _PanelHeader({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.file_present_rounded, color: Color(0xFF1E3A8A)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Informasi & Kontrol Tiket',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  'ID: #${ticket.id}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          StatusBadge(status: ticket.status),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
        color: Color(0xFF94A3B8),
      ),
    );
  }
}

String _initials(String nama) {
  final parts = nama.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return 'PM';
  if (parts.length == 1) return parts.first.substring(0, 2).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

String _durasi(DateTime? createdAt) {
  if (createdAt == null) return '-';
  final diff = DateTime.now().difference(createdAt.toLocal());
  final jam = diff.inHours;
  final menit = diff.inMinutes % 60;
  return '$jam Jam ($menit mnt)';
}

class _PemohonCard extends StatelessWidget {
  const _PemohonCard({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    _initials(ticket.namaPemohon),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticket.namaPemohon,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const Text(
                      'Pelapor Pengaduan Layanan',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: const Text(
              'Terverifikasi WhatsApp',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Color(0xFF047857),
              ),
            ),
          ),
          const Divider(height: 20),
          InkWell(
            onTap: () async {
              try {
                await openWhatsAppChat(ticket.nomorHp);
              } catch (_) {}
            },
            child: Row(
              children: [
                const FaIcon(
                  FontAwesomeIcons.whatsapp,
                  size: 16,
                  color: ChatPalette.green,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ticket.nomorHp,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF047857),
                    ),
                  ),
                ),
                const Text(
                  'Buka WhatsApp',
                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MiniBox(
                  label: 'Waktu Pengajuan',
                  value: DateFormatter.full(ticket.createdAt),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniBox(
                  label: 'Durasi Kerja SLA',
                  value: _durasi(ticket.createdAt),
                  warna: const Color(0xFFB45309),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniBox extends StatelessWidget {
  const _MiniBox({
    required this.label,
    required this.value,
    this.warna = const Color(0xFF334155),
  });

  final String label;
  final String value;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: warna,
            ),
          ),
        ],
      ),
    );
  }
}

class _KeluhanCard extends StatelessWidget {
  const _KeluhanCard({required this.keluhan});

  final String? keluhan;

  @override
  Widget build(BuildContext context) {
    final isi = (keluhan ?? '').trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Text(
        isi.isEmpty ? '-' : '"$isi"',
        style: const TextStyle(
          fontSize: 12.5,
          height: 1.5,
          color: Color(0xFF334155),
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}

class _LayananCard extends StatelessWidget {
  const _LayananCard({
    required this.ticket,
    required this.categoriesFuture,
    required this.timFuture,
    required this.savingKategori,
    required this.onUbahLayanan,
    required this.onKategoriChanged,
    required this.onManageLabels,
    required this.onTimReload,
  });

  final Ticket ticket;
  final Future<List<AdminCategory>>? categoriesFuture;
  final Future<TimDetail>? timFuture;
  final bool savingKategori;
  final VoidCallback onUbahLayanan;
  final ValueChanged<int?> onKategoriChanged;
  final VoidCallback onManageLabels;
  final VoidCallback onTimReload;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Chip(
                icon: Icons.network_wifi_rounded,
                label: ticket.kategori?.namaKategori ?? 'Umum',
                background: const Color(0xFFEFF6FF),
                foreground: const Color(0xFF1E3A8A),
              ),
              if (ticket.currentPegawai?.nama != null)
                _Chip(
                  icon: Icons.person_pin_circle_outlined,
                  label: 'Petugas: ${ticket.currentPegawai!.nama}',
                  background: const Color(0xFFF1F5F9),
                  foreground: const Color(0xFF475569),
                ),
              if (ticket.currentTim?.namaTim != null)
                _Chip(
                  icon: Icons.groups_outlined,
                  label: ticket.currentTim!.namaTim!,
                  background: const Color(0xFFF1F5F9),
                  foreground: const Color(0xFF475569),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: savingKategori
                    ? const Text(
                        'Menyimpan layanan...',
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      )
                    : Text(
                        'Layanan: ${ticket.kategori?.namaKategori ?? 'Belum dipilih'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF475569),
                        ),
                      ),
              ),
              OutlinedButton.icon(
                onPressed: savingKategori ? null : onUbahLayanan,
                icon: const Icon(Icons.label_outline_rounded, size: 15),
                label: const Text('Ubah Layanan'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text(
                'Label',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF94A3B8),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onManageLabels,
                icon: const Icon(Icons.add_rounded, size: 14),
                label: const Text('Kelola Label'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(fontSize: 11.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (ticket.labels.isEmpty)
            const Text(
              'Belum ada label.',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final l in ticket.labels)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: l.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      l.namaLabel ?? '-',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: l.color,
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 14),
          FutureBuilder<TimDetail>(
            future: timFuture,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Memuat pegawai...',
                        style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                );
              }
              if (snap.hasError || !snap.hasData || snap.data!.anggota.isEmpty) {
                return Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Belum ada pegawai untuk layanan ini.',
                        style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      onPressed: onTimReload,
                      tooltip: 'Muat ulang',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                );
              }
              final tim = snap.data!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.groups_rounded,
                        size: 15,
                        color: Color(0xFF1E3A8A),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          tim.namaTim,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        onPressed: onTimReload,
                        tooltip: 'Muat ulang',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  for (final a in tim.anggota)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: const Color(0xFFE2E8F0),
                            child: Text(
                              a.nama.isEmpty ? '?' : a.nama[0].toUpperCase(),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              a.nama,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          if (ticket.currentPegawai?.id == a.id)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDBEAFE),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                'Penanggung jawab',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E3A8A),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: foreground.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _LampiranCard extends StatelessWidget {
  const _LampiranCard({required this.messages});

  final List<Message> messages;

  @override
  Widget build(BuildContext context) {
    final lampiran = messages
        .where((m) => m.lampiran != null && m.lampiran!.trim().isNotEmpty)
        .toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: lampiran.isEmpty
          ? const Text(
              'Belum ada foto yang dilampirkan pada percakapan.',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lampiran Foto (${lampiran.length})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 10),
                for (final m in lampiran)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            attachmentName(m.lampiran!),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 6),
                          AttachmentPreview(
                            url: m.lampiran!,
                            name: attachmentName(m.lampiran!),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _AktivitasCard extends StatelessWidget {
  const _AktivitasCard({required this.ticket, required this.messages});

  final Ticket ticket;
  final List<Message> messages;

  @override
  Widget build(BuildContext context) {
    final sorted = [...messages]..sort((a, b) {
      final at = a.createdAt;
      final bt = b.createdAt;
      if (at == null || bt == null) return 0;
      return bt.compareTo(at);
    });

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Waktu Pengajuan: ${DateFormatter.full(ticket.createdAt)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Waktu Respons Pertama: ${_firstResponse(messages) == null ? 'Belum ada respons' : DateFormatter.full(_firstResponse(messages))}',
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          if (sorted.isEmpty)
            const Text(
              'Belum ada riwayat aktivitas.',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final m in sorted)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 5),
                              child: CircleAvatar(
                                radius: 4,
                                backgroundColor: Color(0xFF1E3A8A),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.fromPegawai
                                        ? 'Balasan petugas'
                                        : (m.fromSistem
                                            ? 'Pesan otomatis'
                                            : 'Pesan pemohon'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                  Text(
                                    DateFormatter.full(m.createdAt),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  DateTime? _firstResponse(List<Message> messages) {
    DateTime? first;
    for (final m in messages) {
      if (m.fromPegawai && m.createdAt != null) {
        if (first == null || m.createdAt!.isBefore(first)) first = m.createdAt;
      }
    }
    return first;
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.ticket,
    required this.readOnly,
    required this.isMine,
    required this.needsTakeOver,
    required this.onTakeOver,
    required this.onClose,
    required this.onTransfer,
  });

  final Ticket ticket;
  final bool readOnly;
  final bool isMine;
  final bool needsTakeOver;
  final VoidCallback? onTakeOver;
  final VoidCallback? onClose;
  final VoidCallback? onTransfer;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (readOnly) {
      child = const _NoticeBox(
        text: 'Mode lihat saja — akun Super Admin tidak dapat mengambil alih, mengoper, membalas, atau menutup aduan.',
        color: Color(0xFFF1F5F9),
        foreground: Color(0xFF475569),
        icon: Icons.visibility_outlined,
      );
    } else if (ticket.isClosed) {
      child = const _NoticeBox(
        text: 'Tiket ini telah diselesaikan',
        color: Color(0xFFECFDF5),
        foreground: Color(0xFF047857),
        icon: Icons.check_circle_outline,
      );
    } else if (isMine) {
      child = Row(
        children: [
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed: onClose,
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: const Text('SELESAIKAN TUGAS'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onTransfer,
              icon: const Icon(Icons.swap_horiz_rounded, size: 16),
              label: const Text('Oper'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      );
    } else if (needsTakeOver) {
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const _NoticeBox(
            text: 'Tiket berstatus Menunggu di antrean umum',
            color: Color(0xFFEFF6FF),
            foreground: Color(0xFF1E3A8A),
            icon: Icons.info_outline,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: onTakeOver,
            icon: const Icon(Icons.person_add_outlined, size: 18),
            label: const Text('Ambil Alih Aduan'),
            style: FilledButton.styleFrom(
              backgroundColor: ChatPalette.greenDark,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      );
    } else {
      child = _NoticeBox(
        text:
            'Sedang ditangani oleh ${ticket.currentPegawai?.nama ?? 'petugas lain'}',
        color: const Color(0xFFFFFBEB),
        foreground: const Color(0xFF92400E),
        icon: Icons.person_outline,
      );
    }

    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: child,
      ),
    );
  }
}

class _NoticeBox extends StatelessWidget {
  const _NoticeBox({
    required this.text,
    required this.color,
    required this.foreground,
    required this.icon,
  });

  final String text;
  final Color color;
  final Color foreground;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: foreground.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: foreground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
