import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/dialog_buttons.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../admin/models/admin_models.dart';
import '../../admin/providers/admin_providers.dart';
import '../models/ticket_models.dart';
import '../providers/ticket_detail_provider.dart';
import '../providers/ticket_providers.dart';
import 'chat_widgets.dart';

/// Halaman Detail Kasus — dibuka dari tombol info di pojok kanan atas
/// halaman chat. Topic (kategori) dan Labels masih bisa diubah, sedangkan
/// info kontak pelanggan bersifat read-only dan tidak dapat diubah.
class CaseDetailsScreen extends ConsumerStatefulWidget {
  const CaseDetailsScreen({super.key, required this.ticketId});

  final int ticketId;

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

  Future<void> _refreshDetail() {
    return ref
        .read(ticketDetailControllerProvider(widget.ticketId).notifier)
        .refresh();
  }

  void _showSnack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveKategori(Ticket ticket, int? newId) async {
    if (newId == null || newId == ticket.kategori?.id || _savingKategori) {
      return;
    }
    setState(() => _savingKategori = true);
    try {
      final repo = ref.read(ticketRepositoryProvider);
      await repo.updateTicket(ticket.id, kategoriId: newId);
      await _refreshDetail();
      List<AdminCategory> cats = [];
      try {
        cats =
            await (_categoriesFuture ??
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
      if (mounted) _showSnack('Kategori berhasil diganti.');
    } catch (e) {
      if (mounted) _showSnack('Gagal mengganti kategori: $e', error: true);
    } finally {
      if (mounted) setState(() => _savingKategori = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ticketDetailControllerProvider(widget.ticketId));

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Detail Aduan'),
          bottom: const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.error_outline_rounded, size: 18),
                text: 'Detail',
              ),
              Tab(
                icon: Icon(Icons.person_outline_rounded, size: 18),
                text: 'Kontak',
              ),
              Tab(
                icon: Icon(Icons.history_rounded, size: 18),
                text: 'Riwayat',
              ),
            ],
          ),
        ),
        body: state.when(
          loading: () => const AppLogoLoader(
            label: 'Memuat detail aduan...',
            logoWidthFactor: 0.14,
            logoMinWidth: 44,
            logoMaxWidth: 80,
          ),
          error: (e, _) => Center(child: Text('Gagal memuat: $e')),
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
            return Column(
              children: [
                _HeaderCard(ticket: ticket),
                Expanded(
                  child: TabBarView(
                    children: [
                      _CaseTab(
                        ticket: ticket,
                        messages: data.messages,
                        selectedKategoriId:
                            _selectedKategoriId ?? ticket.kategori?.id,
                        categoriesFuture: _categoriesFuture,
                        timFuture: _timFuture,
                        savingKategori: _savingKategori,
                        onKategoriChanged: (id) {
                          setState(() => _selectedKategoriId = id);
                          _saveKategori(ticket, id);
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
                      _ContactTab(ticket: ticket),
                      _HistoryTab(messages: data.messages),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _showLabelPicker(Ticket ticket) async {
    List<Label> all = [];
    try {
      all = await ref.read(ticketRepositoryProvider).fetchLabels();
    } catch (e) {
      _showSnack('Gagal memuat label: $e', error: true);
      return;
    }
    final currentIds = {for (final l in ticket.labels) l.id};
    final selected = Set<int?>.from(currentIds);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Kelola Labels'),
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
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.outlineVariant)),
      ),
      child: Row(
        children: [
          CustomerAvatar(nama: ticket.namaPemohon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket.namaPemohon,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${ticket.opd} • ${ticket.kabupatenKota}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CaseTab extends StatelessWidget {
  const _CaseTab({
    required this.ticket,
    required this.messages,
    required this.selectedKategoriId,
    required this.categoriesFuture,
    required this.timFuture,
    required this.savingKategori,
    required this.onKategoriChanged,
    required this.onManageLabels,
    required this.onTimReload,
  });

  final Ticket ticket;
  final List<Message> messages;
  final int? selectedKategoriId;
  final Future<List<AdminCategory>>? categoriesFuture;
  final Future<TimDetail>? timFuture;
  final bool savingKategori;
  final ValueChanged<int?> onKategoriChanged;
  final VoidCallback onManageLabels;
  final VoidCallback onTimReload;

  @override
  Widget build(BuildContext context) {
    final firstResponse = _firstResponseTime();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _FieldLabel('ID Aduan'),
        _InfoBox(
          child: Row(
            children: [
              const Text(
                '# ',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppColors.textTertiary,
                ),
              ),
              Expanded(
                child: Text(
                  ticket.nomorTiket,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: ticket.nomorTiket));
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(content: Text('Nomor aduan disalin.')),
                    );
                },
                icon: const Icon(Icons.copy_rounded, size: 15),
                label: const Text(
                  'Salin',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const _FieldLabel('Kategori', subtitle: 'Menentukan tim yang menangani aduan'),
            const Spacer(),
            if (savingKategori)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 6),
        FutureBuilder<List<AdminCategory>>(
          future: categoriesFuture,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return _InfoBox(
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Memuat kategori...',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            }
            final cats = snap.data ?? [];
            if (cats.isEmpty) {
              return _InfoBox(
                child: Text(
                  ticket.kategori?.namaKategori ?? 'Belum dikategorikan',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }
            return DropdownButtonFormField<int>(
              initialValue: selectedKategoriId,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.list_rounded),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                for (final c in cats)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(
                      c.namaKategori,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: savingKategori ? null : onKategoriChanged,
            );
          },
        ),
        const SizedBox(height: 14),
        const _FieldLabel('Pegawai', subtitle: 'Petugas dari tim kategori terpilih'),
        const SizedBox(height: 6),
        FutureBuilder<TimDetail>(
          future: timFuture,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return _InfoBox(
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Memuat pegawai...',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            }
            if (snap.hasError || !snap.hasData) {
              return _InfoBox(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Belum ada data pegawai untuk kategori ini.',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      onPressed: onTimReload,
                      tooltip: 'Muat ulang',
                    ),
                  ],
                ),
              );
            }
            final tim = snap.data!;
            if (tim.anggota.isEmpty) {
              return const _InfoBox(
                child: Text(
                  'Belum ada pegawai di tim ini.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              );
            }
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.groups_rounded,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            tim.namaTim,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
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
                  ),
                  for (final a in tim.anggota)
                    ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 0,
                      ),
                      leading: CircleAvatar(
                        radius: 15,
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.10,
                        ),
                        child: Text(
                          a.nama.trim().isEmpty
                              ? '?'
                              : a.nama.trim()[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      title: Text(
                        a.nama,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      trailing:
                          (ticket.currentPegawai?.id != null &&
                              a.id == ticket.currentPegawai!.id)
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(
                                  alpha: 0.10,
                                ),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                'Penanggung jawab',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          : null,
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        const _FieldLabel('Saluran'),
        const SizedBox(height: 6),
        _InfoBox(
          child: Row(
            children: [
              const Icon(
                Icons.phone_rounded,
                size: 16,
                color: Color(0xFF25D366),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Whatsapp - ${ticket.currentTim?.namaTim ?? 'Customer Support'}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const _FieldLabel(
              'Label',
              subtitle: 'Tag tambahan untuk penanda, bisa lebih dari satu',
            ),
            const Spacer(),
            OutlinedButton.icon(
              onPressed: onManageLabels,
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text(
                'Tambah',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (ticket.labels.isEmpty)
          const Text(
            'Belum ada label.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: l.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    l.namaLabel ?? '-',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: l.color,
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 14),
        const _FieldLabel('Waktu Dibuat'),
        const SizedBox(height: 6),
        _InfoBox(
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                _fmtDateTime(ticket.createdAt),
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const _FieldLabel('Waktu Respons Pertama'),
        const SizedBox(height: 6),
        _InfoBox(
          child: Row(
            children: [
              const Icon(
                Icons.mark_chat_read_rounded,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                firstResponse == null
                    ? 'Belum ada respons'
                    : _fmtDateTime(firstResponse),
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const _FieldLabel('Durasi Tunggu Respons'),
        const SizedBox(height: 6),
        _InfoBox(
          child: Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                firstResponse == null || ticket.createdAt == null
                    ? '-'
                    : _fmtDuration(
                        firstResponse.difference(ticket.createdAt!.toLocal()),
                      ),
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  DateTime? _firstResponseTime() {
    DateTime? first;
    for (final m in messages) {
      if (m.fromPegawai && m.createdAt != null) {
        if (first == null || m.createdAt!.isBefore(first)) first = m.createdAt;
      }
    }
    return first;
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.subtitle});
  final String text;
  final String? subtitle;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: child,
    );
  }
}

class _ContactTab extends StatelessWidget {
  const _ContactTab({required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _row(Icons.person_rounded, 'Nama Lengkap', ticket.namaPemohon),
        _row(
          Icons.badge_rounded,
          'NIP',
          ticket.nip?.isNotEmpty == true ? ticket.nip! : '-',
        ),
        _row(
          Icons.work_rounded,
          'Jabatan',
          ticket.jabatan?.isNotEmpty == true ? ticket.jabatan! : '-',
        ),
        _row(Icons.account_balance_rounded, 'OPD / Instansi', ticket.opd),
        _row(
          Icons.location_city_rounded,
          'Kabupaten / Kota',
          ticket.kabupatenKota,
        ),
        _row(Icons.phone_rounded, 'Nomor WhatsApp', ticket.nomorHp),
        _row(
          Icons.mail_rounded,
          'Email',
          ticket.email?.isNotEmpty == true ? ticket.email! : '-',
        ),
        _row(
          Icons.category_rounded,
          'Kategori',
          ticket.kategori?.namaKategori ?? '-',
        ),
        _row(
          Icons.groups_rounded,
          'Tim Penanganan',
          ticket.currentTim?.namaTim ?? '-',
        ),
      ],
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({required this.messages});
  final List<Message> messages;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada riwayat chat.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
      );
    }
    final sorted = [...messages]
      ..sort((a, b) {
        final at = a.createdAt;
        final bt = b.createdAt;
        if (at == null || bt == null) return 0;
        return at.compareTo(bt);
      });
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: sorted.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final m = sorted[i];
        final who = m.fromPegawai
            ? (m.pegawai?.nama?.isNotEmpty == true
                  ? m.pegawai!.nama!
                  : 'Pegawai')
            : (m.fromSistem ? 'Sistem' : 'Pelanggan');
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      who,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Text(
                    _fmtDateTime(m.createdAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
              if (_showBubbleText(m)) ...[
                const SizedBox(height: 4),
                Text(
                  m.isiPesan,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ],
              if (m.lampiran != null && m.lampiran!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: AttachmentPreview(
                    url: m.lampiran!,
                    name: m.lampiran!.split('/').last,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Placeholder media dari webhook tidak perlu ditampilkan sebagai teks.
bool _showBubbleText(Message m) {
  final text = m.isiPesan.trim();
  if (text.isEmpty) return false;
  return !RegExp(r'^\[Lampiran diterima:.*\]$').hasMatch(text);
}

String _fmtDateTime(DateTime? d) {
  if (d == null) return '-';
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}';
}

String _fmtDuration(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}
