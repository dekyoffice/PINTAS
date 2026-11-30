import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class ActivityLogScreen extends ConsumerStatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  ConsumerState<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends ConsumerState<ActivityLogScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(activityLogControllerProvider.notifier).loadMore();
    }
  }

  ActivityLogFilter get _filter =>
      ref.read(activityLogControllerProvider.notifier).filter;

  void _apply(ActivityLogFilter f) {
    ref.read(activityLogControllerProvider.notifier).applyFilter(f);
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: _filter.customFrom != null && _filter.customTo != null
          ? DateTimeRange(start: _filter.customFrom!, end: _filter.customTo!)
          : null,
    );
    if (picked != null) {
      _apply(
        _filter.copyWith(
          preset: ActivityDatePreset.custom,
          customFrom: () => picked.start,
          customTo: () => picked.end,
        ),
      );
    }
  }

  Future<void> _export() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final path = await ref
          .read(activityLogControllerProvider.notifier)
          .exportCsv();
      if (path == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tidak ada data untuk diekspor.')),
          );
        }
        return;
      }
      await Share.shareXFiles([XFile(path)], text: 'Log Aktivitas PINTAS');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal mengekspor: $e')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(activityLogControllerProvider);
    final filter = ref.watch(activityLogControllerProvider.notifier).filter;
    final state = ref.watch(activityLogControllerProvider);
    final users = ref.watch(usersControllerProvider).valueOrNull ?? [];
    final refs = ref.watch(referenceListsProvider).valueOrNull;
    final bidangList = refs?.bidang ?? [];
    final timList = (refs?.tims ?? [])
        .where((t) => filter.bidangId == null || t.bidangId == filter.bidangId)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Aktivitas'),
        actions: [
          IconButton(
            tooltip: filter.sortDesc ? 'Terbaru dulu' : 'Terlama dulu',
            icon: Icon(
              filter.sortDesc
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
            ),
            onPressed: () =>
                _apply(filter.copyWith(sortDesc: !filter.sortDesc)),
          ),
          _exporting
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  tooltip: 'Export CSV',
                  icon: const Icon(Icons.ios_share_rounded),
                  onPressed: _export,
                ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (v) =>
                  _apply(filter.copyWith(search: () => v.trim())),
              decoration: InputDecoration(
                hintText: 'Cari aktivitas, aduan, atau nama pegawai...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          _apply(filter.copyWith(search: () => null));
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                _presetChip('Semua', ActivityDatePreset.semua, filter),
                _presetChip('Hari ini', ActivityDatePreset.hariIni, filter),
                _presetChip('7 hari', ActivityDatePreset.tujuhHari, filter),
                _presetChip(
                  '30 hari',
                  ActivityDatePreset.tigaPuluhHari,
                  filter,
                ),
                _presetChip('Bulan ini', ActivityDatePreset.bulanIni, filter),
                ChoiceChip(
                  label: Text(
                    filter.preset == ActivityDatePreset.custom &&
                            filter.customFrom != null
                        ? '${_shortDate(filter.customFrom!)} – ${_shortDate(filter.customTo ?? filter.customFrom!)}'
                        : 'Custom',
                  ),
                  selected: filter.preset == ActivityDatePreset.custom,
                  showCheckmark: false,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: filter.preset == ActivityDatePreset.custom
                        ? Colors.white
                        : AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => _pickCustomRange(),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: filter.jenis,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Jenis aktivitas',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final (value, label) in activityTypeOptions)
                        DropdownMenuItem(
                          value: value,
                          child: Text(label, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => _apply(filter.copyWith(jenis: v ?? '')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    initialValue: filter.pegawaiId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Pelaku',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Semua pegawai'),
                      ),
                      for (final u in users)
                        DropdownMenuItem(
                          value: u.id,
                          child: Text(u.nama, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) =>
                        _apply(filter.copyWith(pegawaiId: () => v)),
                  ),
                ),
                if (filter.hasActiveFilter) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Reset filter',
                    icon: const Icon(Icons.filter_alt_off_rounded),
                    onPressed: () {
                      _searchController.clear();
                      ref.read(activityLogControllerProvider.notifier).reset();
                    },
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    initialValue: filter.bidangId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Bidang / Unit',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Semua bidang'),
                      ),
                      for (final b in bidangList)
                        DropdownMenuItem(
                          value: b.id,
                          child: Text(
                            b.namaBidang,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => _apply(
                      filter.copyWith(bidangId: () => v, timId: () => null),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    initialValue: filter.timId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Tim',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Semua tim'),
                      ),
                      for (final t in timList)
                        DropdownMenuItem(
                          value: t.id,
                          child: Text(
                            t.namaTim,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => _apply(filter.copyWith(timId: () => v)),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
            child: Align(
              alignment: Alignment.centerLeft,
              child: state.maybeWhen(
                data: (page) => Text(
                  'Menampilkan ${page.items.length} dari ${page.total} aktivitas',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                orElse: () => const SizedBox.shrink(),
              ),
            ),
          ),
          Expanded(
            child: state.when(
              loading: () => const AppLogoLoader(
                label: 'Memuat log aktivitas...',
                logoWidthFactor: 0.14,
                logoMinWidth: 44,
                logoMaxWidth: 80,
              ),
              error: (error, _) => Center(child: Text(error.toString())),
              data: (page) {
                if (page.items.isEmpty) {
                  return const Center(child: Text('Belum ada aktivitas.'));
                }
                final rows = _groupByDate(page.items);
                return RefreshIndicator(
                  onRefresh: () => ref
                      .read(activityLogControllerProvider.notifier)
                      .refresh(),
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    itemCount: rows.length + (page.hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= rows.length) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      final row = rows[index];
                      if (row is DateTime) return _DateHeader(date: row);
                      final item = row as AdminActivityLog;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _ActivityLogTile(
                          item: item,
                          onDetail: () => _showDetail(item),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _presetChip(
    String label,
    ActivityDatePreset preset,
    ActivityLogFilter filter,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: filter.preset == preset,
        showCheckmark: false,
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          color: filter.preset == preset
              ? Colors.white
              : AppColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => _apply(filter.copyWith(preset: preset)),
      ),
    );
  }

  void _showDetail(AdminActivityLog item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (_, controller) =>
            _DetailSheet(item: item, scrollController: controller),
      ),
    );
  }
}

class _DetailSheet extends StatelessWidget {
  const _DetailSheet({required this.item, required this.scrollController});

  final AdminActivityLog item;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final meta = item.metadata ?? {};
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.outline,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          _activityLabel(item.aktivitas),
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          item.deskripsi,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 16),
        _row('Waktu', _fullDateTime(item.createdAt)),
        _row('Pelaku', item.pegawai ?? '-'),
        _row('Role', _roleLabel(item.pegawaiRole)),
        _row('Bidang', item.bidang ?? '-'),
        _row('Tim', item.tim ?? '-'),
        _row('Aduan', item.tiket ?? '-'),
        _row('Aktivitas', item.aktivitas),
        if (meta['sebelum'] != null)
          _row('Sebelumnya', _metaText(meta['sebelum'])),
        if (meta['sesudah'] != null)
          _row('Sesudahnya', _metaText(meta['sesudah'])),
        for (final e in meta.entries)
          if (e.key != 'sebelum' && e.key != 'sesudah')
            _row(_prettyKey(e.key), _metaText(e.value)),
        _row('IP Address', item.ipAddress ?? '-'),
        _row('User Agent', item.userAgent ?? '-'),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textTertiary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _roleLabel(String? role) {
  switch (role) {
    case 'super_admin':
      return 'Super Admin';
    case 'admin':
      return 'Admin';
    case 'anggota_tim':
      return 'Pegawai';
    case null:
    case '':
      return '-';
    default:
      return role!;
  }
}

String _prettyKey(String key) {
  return key
      .replaceAll('_', ' ')
      .split(' ')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

String _metaText(dynamic v) {
  if (v == null) return '-';
  if (v is Map) {
    return (v as Map).entries
        .map((e) => '${_prettyKey(e.key.toString())}: ${e.value ?? '-'}')
        .join('\n');
  }
  if (v is List) return v.map((e) => e.toString()).join(', ');
  if (v is bool) return v ? 'Ya' : 'Tidak';
  return v.toString();
}

String _activityLabel(String key) {
  for (final (value, label) in activityTypeOptions) {
    if (value == key) return label;
  }
  return key.replaceAll('_', ' ');
}

String _shortDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

class _ActivityLogTile extends StatelessWidget {
  const _ActivityLogTile({required this.item, required this.onDetail});

  final AdminActivityLog item;
  final VoidCallback onDetail;

  IconData get _icon {
    switch (item.aktivitas) {
      case 'tiket_dibuat':
        return Icons.add_circle_outline;
      case 'tiket_dihapus':
        return Icons.delete_outline;
      case 'menetapkan_kategori':
        return Icons.label_outline;
      case 'oper_tiket':
      case 'take_over':
        return Icons.swap_horiz;
      case 'case_close':
        return Icons.check_circle_outline;
      case 'membalas_pesan':
        return Icons.chat_bubble_outline;
      case 'ubah_password':
        return Icons.key_outlined;
      case 'login':
        return Icons.login;
      case 'logout':
        return Icons.logout;
      default:
        return Icons.history;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Icon(_icon, color: AppColors.primary, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.deskripsi,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (item.pegawai != null) item.pegawai!,
                          if (item.tiket != null) item.tiket!,
                          _formatTime(item.createdAt),
                        ].join(' · '),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      if (item.tim != null || item.bidang != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Wrap(
                            spacing: 6,
                            children: [
                              if (item.bidang != null)
                                _miniChip(
                                  Icons.account_balance_outlined,
                                  item.bidang!,
                                ),
                              if (item.tim != null)
                                _miniChip(Icons.groups_outlined, item.tim!),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onDetail,
                icon: const Icon(Icons.visibility_outlined, size: 15),
                label: const Text(
                  'Lihat Detail',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

List<Object> _groupByDate(List<AdminActivityLog> logs) {
  final sorted = [...logs]
    ..sort((a, b) {
      final at = a.createdAt;
      final bt = b.createdAt;
      if (at == null || bt == null) return 0;
      return bt.compareTo(at);
    });
  final rows = <Object>[];
  DateTime? currentDay;
  for (final log in sorted) {
    final dt = log.createdAt?.toLocal();
    final day = dt == null
        ? DateTime(1970)
        : DateTime(dt.year, dt.month, dt.day);
    if (day != currentDay) {
      currentDay = day;
      rows.add(day);
    }
    rows.add(log);
  }
  return rows;
}

String _dateLabel(DateTime day) {
  if (day.year == 1970) return 'Lainnya';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  if (day == today) return 'Hari Ini';
  if (day == yesterday) return 'Kemarin';
  const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${days[day.weekday - 1]}, ${day.day} ${months[day.month - 1]} ${day.year}';
}

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        children: [
          const Expanded(
            child: Divider(color: AppColors.outlineVariant, thickness: 1),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.14),
              ),
            ),
            child: Text(
              _dateLabel(date),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          const Expanded(
            child: Divider(color: AppColors.outlineVariant, thickness: 1),
          ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime? date) {
  if (date == null) return '';
  return DateFormat('d MMM yyyy, HH:mm').format(date.toLocal());
}

String _formatTime(DateTime? date) {
  if (date == null) return '';
  return DateFormat('HH:mm').format(date.toLocal());
}

String _fullDateTime(DateTime? date) {
  if (date == null) return '-';
  final d = date.toLocal();
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  final ss = d.second.toString().padLeft(2, '0');
  return '${d.day} ${months[d.month - 1]} ${d.year}, $hh:$mm:$ss';
}
