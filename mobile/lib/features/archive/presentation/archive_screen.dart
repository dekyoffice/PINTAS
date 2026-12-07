import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../core/realtime/realtime_providers.dart';
import '../../../core/realtime/realtime_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/dialog_buttons.dart';
import '../../../shared/widgets/app_error_view.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../auth/providers/auth_providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../statistics/presentation/statistics_screen.dart';
import '../../ticket/data/ticket_repository.dart';
import '../../ticket/models/ticket_models.dart';
import '../../ticket/providers/ticket_providers.dart';
import '../../ticket/presentation/ticket_detail_screen.dart';
import '../utils/archive_pdf.dart';

class ArchiveScreen extends ConsumerStatefulWidget {
  const ArchiveScreen({super.key});

  @override
  ConsumerState<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends ConsumerState<ArchiveScreen> {
  final _searchController = TextEditingController();
  int? _kategoriId;
  List<Category> _layananList = const [];
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    // Data arsip diperbarui lewat event real-time (websocket), bukan polling.
    _loadLayanan();
  }

  Future<void> _loadLayanan() async {
    try {
      final list = await ref.read(ticketRepositoryProvider).fetchCategories();
      if (!mounted) return;
      setState(() => _layananList = list);
    } catch (_) {
      // Dropdown tetap kosong bila daftar layanan gagal dimuat.
    }
  }

  String? get _layananNama {
    for (final layanan in _layananList) {
      if (layanan.id == _kategoriId) return layanan.namaKategori;
    }
    return null;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilter() {
    final search = _searchController.text.trim();
    ref
        .read(archiveControllerProvider.notifier)
        .applyFilter(
          TicketFilter(
            status: 'selesai',
            search: search.isEmpty ? null : search,
            kategori: _kategoriId,
            startDate: _startDate == null
                ? null
                : '${_startDate!.year.toString().padLeft(4, '0')}-${_startDate!.month.toString().padLeft(2, '0')}-${_startDate!.day.toString().padLeft(2, '0')}',
            endDate: _endDate == null
                ? null
                : '${_endDate!.year.toString().padLeft(4, '0')}-${_endDate!.month.toString().padLeft(2, '0')}-${_endDate!.day.toString().padLeft(2, '0')}',
          ),
        );
  }

  void _reset() {
    _searchController.clear();
    setState(() {
      _kategoriId = null;
      _startDate = null;
      _endDate = null;
    });
    _applyFilter();
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _applyFilter();
    }
  }

  Future<void> _pickBulan() async {
    final now = DateTime.now();
    int selMonth = _startDate?.month ?? now.month;
    int selYear = _startDate?.year ?? now.year;
    final picked = await showDialog<DateTimeRange>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text(
            'Pilih Bulan',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: selMonth,
                decoration: const InputDecoration(
                  labelText: 'Bulan',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: List.generate(
                  12,
                  (i) => DropdownMenuItem(
                    value: i + 1,
                    child: Text(_bulanNamaLengkap(i + 1)),
                  ),
                ),
                onChanged: (v) => setStateDialog(() => selMonth = v!),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: selYear,
                decoration: const InputDecoration(
                  labelText: 'Tahun',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: List.generate(
                  6,
                  (i) => DropdownMenuItem(
                    value: now.year - i,
                    child: Text('${now.year - i}'),
                  ),
                ),
                onChanged: (v) => setStateDialog(() => selYear = v!),
              ),
            ],
          ),
          actions: [
            BatalButton(onPressed: () => Navigator.pop(ctx)),
            FilledButton(
              onPressed: () => Navigator.pop(
                ctx,
                DateTimeRange(
                  start: DateTime(selYear, selMonth, 1),
                  end: DateTime(selYear, selMonth + 1, 0),
                ),
              ),
              child: const Text('Pilih'),
            ),
          ],
        ),
      ),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _applyFilter();
    }
  }

  Future<void> _pickTahun() async {
    final now = DateTime.now();
    int selYear = _startDate?.year ?? now.year;
    final pickedYear = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text(
            'Pilih Tahun',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: DropdownButtonFormField<int>(
            initialValue: selYear,
            decoration: const InputDecoration(
              labelText: 'Tahun',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: List.generate(
              6,
              (i) => DropdownMenuItem(
                value: now.year - i,
                child: Text('${now.year - i}'),
              ),
            ),
            onChanged: (v) => setStateDialog(() => selYear = v!),
          ),
          actions: [
            BatalButton(onPressed: () => Navigator.pop(ctx)),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, selYear),
              child: const Text('Pilih'),
            ),
          ],
        ),
      ),
    );
    if (pickedYear != null) {
      setState(() {
        _startDate = DateTime(pickedYear, 1, 1);
        _endDate = DateTime(pickedYear, 12, 31);
      });
      _applyFilter();
    }
  }

  String _bulanNama(int m) {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return names[m - 1];
  }

  String _bulanNamaLengkap(int m) {
    const names = [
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
    return names[m - 1];
  }

  Future<void> _showCetakDialog(BuildContext context) async {
    final now = DateTime.now();
    int selectedMonth = now.month;
    int selectedYear = now.year;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text(
            'Cetak Arsip PDF',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Pilih periode cetak:',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 12),
                _cetakOption(
                  icon: Icons.filter_alt_rounded,
                  title: 'Sesuai Filter Saat Ini',
                  subtitle: _startDate == null
                      ? 'Semua yang tampil (tanpa tanggal)'
                      : '${_fmtDate(_startDate!)} – ${_fmtDate(_endDate!)}',
                  onTap: () {
                    Navigator.pop(ctx);
                    _doCetak(
                      startDate: _startDate,
                      endDate: _endDate,
                      periodeLabel: _startDate == null
                          ? 'Semua Arsip (Filter Saat Ini)'
                          : '${_fmtDate(_startDate!)} – ${_fmtDate(_endDate!)}',
                    );
                  },
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.calendar_month_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Pilih Bulan',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: selectedMonth,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Bulan',
                                isDense: true,
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                              ),
                              items: List.generate(
                                12,
                                (i) => DropdownMenuItem(
                                  value: i + 1,
                                  child: Text(
                                    _bulanNama(i + 1),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ),
                              onChanged: (v) =>
                                  setStateDialog(() => selectedMonth = v!),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: selectedYear,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Tahun',
                                isDense: true,
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                              ),
                              items: List.generate(
                                6,
                                (i) => DropdownMenuItem(
                                  value: now.year - i,
                                  child: Text(
                                    '${now.year - i}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ),
                              onChanged: (v) =>
                                  setStateDialog(() => selectedYear = v!),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            final s = DateTime(selectedYear, selectedMonth, 1);
                            final e = DateTime(
                              selectedYear,
                              selectedMonth + 1,
                              0,
                            );
                            Navigator.pop(ctx);
                            _doCetak(
                              startDate: s,
                              endDate: e,
                              periodeLabel:
                                  '${_bulanNamaLengkap(selectedMonth)} $selectedYear',
                            );
                          },
                          icon: const Icon(Icons.print_rounded, size: 18),
                          label: const Text('Cetak Bulan Ini'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Satu Tahun Penuh',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int>(
                        initialValue: selectedYear,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Pilih Tahun',
                          isDense: true,
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                        ),
                        items: List.generate(
                          6,
                          (i) => DropdownMenuItem(
                            value: now.year - i,
                            child: Text('${now.year - i}'),
                          ),
                        ),
                        onChanged: (v) =>
                            setStateDialog(() => selectedYear = v!),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            final s = DateTime(selectedYear, 1, 1);
                            final e = DateTime(selectedYear, 12, 31);
                            Navigator.pop(ctx);
                            _doCetak(
                              startDate: s,
                              endDate: e,
                              periodeLabel: 'Tahun $selectedYear',
                            );
                          },
                          icon: const Icon(Icons.print_outlined, size: 18),
                          label: Text('Cetak Tahun $selectedYear'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _cetakOption(
                  icon: Icons.all_inbox_rounded,
                  title: 'Semua Arsip',
                  subtitle: 'Tanpa filter tanggal (seluruh data selesai)',
                  onTap: () {
                    Navigator.pop(ctx);
                    _doCetak(
                      startDate: null,
                      endDate: null,
                      periodeLabel: 'Semua Arsip',
                    );
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cetakOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }

  Future<void> _doCetak({
    DateTime? startDate,
    DateTime? endDate,
    required String periodeLabel,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Menyiapkan PDF...')));
    try {
      final repo = ref.read(ticketRepositoryProvider);
      final List<Ticket> all = [];
      int page = 1;
      bool hasMore = true;
      String? fmt(DateTime? d) => d == null
          ? null
          : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      while (hasMore) {
        final filter = TicketFilter(
          status: 'selesai',
          kategori: _kategoriId,
          search: _searchController.text.trim().isEmpty
              ? null
              : _searchController.text.trim(),
          startDate: fmt(startDate),
          endDate: fmt(endDate),
          page: page,
        );
        final result = await repo.fetchTickets(filter.copyWith(page: page));
        all.addAll(result.items);
        hasMore = result.meta.currentPage < result.meta.lastPage;
        page++;
        if (page > 100) break;
      }
      if (all.isEmpty) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFEA580C),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tidak ada arsip pada $periodeLabel, tidak bisa dicetak.',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 3),
          ),
        );
        return;
      }
      final pdfBytes = await ArchivePdfGenerator.generate(
        tickets: all,
        periodeLabel: periodeLabel,
        layananLabel: _layananNama,
        dicetakOleh: ref.read(authControllerProvider).valueOrNull?.nama,
      );
      await Printing.layoutPdf(
        onLayout: (_) async => pdfBytes,
        name:
            'Arsip_${periodeLabel.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')}.pdf',
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal cetak: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(archiveControllerProvider);
    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (prev, next) {
      final event = next.valueOrNull;
      if (event != null && event.isTicketUpdated) {
        ref.read(archiveControllerProvider.notifier).refresh();
      }
    });
    return Scaffold(
      appBar: AppBar(
        title: const Text('Arsip'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print_rounded),
            tooltip: 'Cetak PDF',
            onPressed: () => _showCetakDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.filter_alt_outlined),
            tooltip: 'Reset filter',
            onPressed: _reset,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(archiveControllerProvider.notifier).refresh(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _applyFilter(),
              decoration: InputDecoration(
                hintText: 'Cari nama / dinas',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _applyFilter();
                        },
                      )
                    : null,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    initialValue: _kategoriId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Layanan',
                      prefixIcon: Icon(Icons.category_outlined),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Semua layanan'),
                      ),
                      for (final layanan in _layananList)
                        DropdownMenuItem(
                          value: layanan.id,
                          child: Text(layanan.namaKategori ?? '-'),
                        ),
                    ],
                    onChanged: (v) {
                      setState(() => _kategoriId = v);
                      _applyFilter();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: _pickDateRange,
                  icon: const Icon(Icons.date_range_outlined, size: 18),
                  label: Text(
                    _startDate == null
                        ? 'Rentang Tanggal'
                        : '${_fmtDate(_startDate!)} – ${_fmtDate(_endDate!)}',
                    style: TextStyle(
                      color: _startDate != null ? Colors.black87 : Colors.grey,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickBulan,
                    icon: const Icon(Icons.calendar_month_rounded, size: 16),
                    label: const Text('Bulan', style: TextStyle(fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTahun,
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: const Text('Tahun', style: TextStyle(fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _startDate = DateTime(DateTime.now().year, 1, 1);
                        _endDate = DateTime(DateTime.now().year, 12, 31);
                      });
                      _applyFilter();
                    },
                    icon: const Icon(Icons.event_rounded, size: 16),
                    label: const Text(
                      'Tahun Ini',
                      style: TextStyle(fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: state.when(
              loading: () => const AppLogoLoader(
                label: 'Memuat arsip...',
                logoWidthFactor: 0.14,
                logoMinWidth: 44,
                logoMaxWidth: 80,
              ),
              error: (error, _) => AppErrorView(
                message: error.toString(),
                onRetry: () =>
                    ref.read(archiveControllerProvider.notifier).refresh(),
              ),
              data: (data) {
                return RefreshIndicator(
                  onRefresh: () async {
                    await ref
                        .read(archiveControllerProvider.notifier)
                        .refresh();
                    ref.invalidate(statisticsControllerProvider);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    children: [
                      if (data.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Column(
                            children: [
                              Icon(
                                Icons.archive,
                                size: 56,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Belum ada aduan selesai',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        )
                      else
                        for (var i = 0; i < data.items.length; i++) ...[
                          _ArchiveTicketTile(
                            ticket: data.items[i],
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TicketDetailScreen(
                                  ticketId: data.items[i].id,
                                ),
                              ),
                            ),
                          ),
                          if (i != data.items.length - 1)
                            const SizedBox(height: 10),
                        ],
                      const SizedBox(height: 24),
                      const Divider(height: 1),
                      const SizedBox(height: 18),
                      const StatisticsSection(),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchiveTicketTile extends StatelessWidget {
  const _ArchiveTicketTile({required this.ticket, required this.onTap});
  final Ticket ticket;
  final VoidCallback onTap;

  String _kendala(Ticket t) {
    final text = (t.keluhan ?? t.lastMessage ?? '').trim();
    return text.isEmpty ? 'Tidak ada keterangan.' : text.replaceAll('\n', ' ');
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '-';
    final l = d.toLocal();
    return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}/${l.year}';
  }

  @override
  Widget build(BuildContext context) {
    final channelSub =
        ticket.kategori?.namaKategori ?? ticket.currentTim?.namaTim ?? 'Aduan';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'WhatsApp - $channelSub',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Text(
                        'SELESAI',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ticket.namaPemohon,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '#${ticket.nomorTiket} | ${ticket.kategori?.namaKategori ?? '-'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Masuk',
                          style: TextStyle(
                            fontSize: 9,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        Text(
                          _fmtDate(ticket.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textTertiary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _kendala(ticket),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFDBEAFE)),
                      ),
                      child: Text(
                        ticket.currentTim?.namaTim ?? '-',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF5FF),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE9D5FF)),
                      ),
                      child: Text(
                        ticket.kategori?.namaKategori ?? '-',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF9333EA),
                        ),
                      ),
                    ),
                    if (ticket.currentPegawai?.nama != null &&
                        ticket.currentPegawai!.nama!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFDCFCE7)),
                        ),
                        child: Text(
                          'PJ: ${ticket.currentPegawai!.nama}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF15803D),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
