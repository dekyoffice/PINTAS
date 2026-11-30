import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../core/realtime/realtime_providers.dart';
import '../../../core/realtime/realtime_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/user.dart';
import '../../../shared/widgets/app_error_view.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../auth/providers/auth_providers.dart';
import '../../ticket/data/ticket_repository.dart';
import '../../ticket/models/ticket_models.dart';
import '../../ticket/providers/ticket_counts_provider.dart';
import '../../ticket/providers/ticket_providers.dart';
import '../models/dashboard_models.dart';
import '../providers/dashboard_providers.dart';
import 'dashboard_widgets.dart';

class DashboardBidangScreen extends ConsumerStatefulWidget {
  const DashboardBidangScreen({super.key, required this.bidangId});

  final int bidangId;

  @override
  ConsumerState<DashboardBidangScreen> createState() =>
      _DashboardBidangScreenState();
}

class _DashboardBidangScreenState extends ConsumerState<DashboardBidangScreen> {
  Timer? _refreshDebounce;
  int _trenDays = 7;

  @override
  void dispose() {
    _refreshDebounce?.cancel();
    super.dispose();
  }

  void _scheduleRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      ref
          .read(dashboardBidangControllerProvider(widget.bidangId).notifier)
          .refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final state = ref.watch(dashboardBidangControllerProvider(widget.bidangId));

    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (prev, next) {
      final event = next.valueOrNull;
      if (event == null) return;
      if (event.isTicketCreated ||
          event.isTicketUpdated ||
          event.isMessageCreated) {
        _scheduleRefresh();
      }
    });

    return _buildBody(user, state);
  }

  Widget _buildBody(User? user, DashboardBidangState state) {
    if (state.isLoadingInitial && state.data == null) {
      return const AppLogoLoader(
        label: 'Memuat dashboard bidang...',
        logoWidthFactor: 0.14,
        logoMinWidth: 44,
        logoMaxWidth: 80,
      );
    }

    final data = state.data;
    if (data == null) {
      return AppErrorView(
        message: state.error ?? 'Gagal memuat dashboard bidang.',
        onRetry: () => ref
            .read(dashboardBidangControllerProvider(widget.bidangId).notifier)
            .retry(),
      );
    }

    final showPerformaPegawai = user?.isSuperAdmin == true;

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: Colors.white,
      onRefresh: () => ref
          .read(dashboardBidangControllerProvider(widget.bidangId).notifier)
          .refresh(),
      child: ListView(
        key: const PageStorageKey('dashboard_bidang_list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (state.isRefreshing)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: const LinearProgressIndicator(minHeight: 3),
              ),
            ),
          _BidangHeader(bidang: data, user: user),
          const SizedBox(height: 16),
          _SummaryGrid(
            ringkasan: data.ringkasan,
            tiketSayaCount: data.tiketSayaCount,
          ),
          SectionHeader(
title: 'Antrian Aduan Bidang',
              subtitle:
                  'Aduan bidang mengantre, paling lama di atas + level urgensi',
          ),
          _SyncedBidangAduanList(
            bidangId: widget.bidangId,
            mode: _SyncedBidangMode.aksiCepat,
          ),
          SectionHeader(
            title: 'Status Tim',
            subtitle: 'Anggota & ketersediaan tim',
          ),
          if (data.statusTim.isEmpty)
            const EmptySection(message: 'Belum ada tim pada bidang ini.')
          else
            for (final tim in data.statusTim) _TimStatusTile(tim: tim),
          SectionHeader(
            title: 'Performa Tim',
            subtitle: 'Aduan ditangani per tim',
          ),
          if (data.performaTim.isEmpty)
            const EmptySection(message: 'Belum ada data performa tim.')
          else
            for (final row in data.performaTim) _ProgressRow(item: row),
          if (showPerformaPegawai) ...[
            SectionHeader(
              title: 'Performa Pegawai',
              subtitle: 'Aduan ditangani per pegawai',
            ),
            if (data.performaPegawai.isEmpty)
              const EmptySection(message: 'Belum ada data performa pegawai.')
            else
              for (final row in data.performaPegawai)
                _PegawaiProgressRow(item: row),
          ],
          SectionHeader(
            title: 'Tren Bidang',
            subtitle: 'Jumlah aduan per hari',
          ),
          _PeriodToggle(
            days: _trenDays,
            onChanged: (days) {
              setState(() => _trenDays = days);
              ref
                  .read(
                    dashboardBidangControllerProvider(widget.bidangId).notifier,
                  )
                  .setDays(days);
            },
          ),
          const SizedBox(height: 10),
          _TrendChart(tren: data.tren),
          SectionHeader(
            title: 'Kategori Bidang',
            subtitle: 'Distribusi aduan per kategori',
          ),
          if (data.kategori.isEmpty)
            const EmptySection(message: 'Belum ada data kategori.')
          else
            _KategoriChart(items: data.kategori),
        ],
      ),
    );
  }
}

class _BidangHeader extends StatelessWidget {
  const _BidangHeader({required this.bidang, required this.user});

  final BidangDashboard bidang;
  final User? user;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF00339C), Color(0xFF002778)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -20,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -16,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/lambang_kalbar.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Dashboard Bidang',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            bidang.namaBidang,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                              shadows: [
                                Shadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.10),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.layers_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.apartment_rounded,
                          color: AppColors.primary,
                          size: 14,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'PINTAS'
                          '${user?.tim != null ? ' · ${user!.tim}' : ''}',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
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
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.ringkasan, required this.tiketSayaCount});

  final DashboardSummary ringkasan;
  final int tiketSayaCount;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.48,
      children: [
        _SummaryCard(
          label: 'Menunggu',
          value: ringkasan.tiketBaru,
          icon: Icons.hourglass_top_rounded,
          color: AppColors.statusMenunggu,
        ),
        _SummaryCard(
          label: 'Aduan Saya',
          value: tiketSayaCount,
          icon: Icons.assignment_rounded,
          color: AppColors.primary,
        ),
        _SummaryCard(
          label: 'Diproses',
          value: ringkasan.tiketDiproses,
          icon: Icons.sync_rounded,
          color: AppColors.statusDiproses,
        ),
        _SummaryCard(
          label: 'Selesai',
          value: ringkasan.tiketSelesai,
          icon: Icons.verified_rounded,
          color: AppColors.statusSelesai,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const Spacer(),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_outward_rounded,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: -0.8,
                height: 1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimStatusTile extends StatelessWidget {
  const _TimStatusTile({required this.tim});

  final TimStatus tim;

  @override
  Widget build(BuildContext context) {
    final aktif = tim.anggotaAktif;
    final siap = aktif > 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.groups_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tim.namaTim,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${tim.jumlahAnggota} anggota · $aktif aktif',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: (siap ? AppColors.statusSelesai : AppColors.textTertiary)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color:
                      (siap ? AppColors.statusSelesai : AppColors.textTertiary)
                          .withValues(alpha: 0.18),
                ),
              ),
              child: Text(
                siap ? 'SIAP' : 'OFF',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: siap
                      ? AppColors.statusSelesai
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.item});

  final TimPerformance item;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.groups_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.tim,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${item.tiket} aduan',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (item.progres / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: AppColors.surfaceVariant,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '${item.selesai} selesai',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${item.progres.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.primary,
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

class _PegawaiProgressRow extends StatelessWidget {
  const _PegawaiProgressRow({required this.item});

  final PegawaiPerformance item;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    size: 18,
                    color: Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.pegawai,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (item.tim != null)
                        Text(
                          item.tim!,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${item.tiket} aduan',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (item.progres / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: AppColors.surfaceVariant,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF2563EB),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '${item.selesai} selesai',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${item.progres.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF2563EB),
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

class _PeriodToggle extends StatelessWidget {
  const _PeriodToggle({required this.days, required this.onChanged});

  final int days;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final option in const [7, 30])
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('$option Hari'),
              selected: days == option,
              showCheckmark: false,
              selectedColor: AppColors.primary,
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppColors.outlineVariant),
              labelStyle: TextStyle(
                color: days == option ? Colors.white : AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (_) => onChanged(option),
            ),
          ),
      ],
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.tren});

  final List<DailyTotal> tren;

  @override
  Widget build(BuildContext context) {
    if (tren.isEmpty) {
      return const EmptySection(
        message: 'Belum ada data tren.',
        icon: Icons.bar_chart_rounded,
      );
    }

    final maxTotal = tren.fold<int>(
      1,
      (max, e) => e.total > max ? e.total : max,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
      child: SizedBox(
        height: 180,
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: (tren.length - 1).toDouble(),
            minY: 0,
            maxY: (maxTotal + 1).toDouble(),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  getTitlesWidget: (v, _) => Text(
                    v.toInt().toString(),
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textTertiary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index < 0 || index >= tren.length)
                      return const SizedBox.shrink();
                    final date = tren[index].tanggal;
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${date.day}/${date.month}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textTertiary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  },
                ),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
            ),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: 1,
              getDrawingHorizontalLine: (_) =>
                  FlLine(color: AppColors.outlineVariant, strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => AppColors.primary,
                getTooltipItems: (spots) => spots
                    .map(
                      (s) => LineTooltipItem(
                        '${s.y.toInt()} aduan',
                        const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (var i = 0; i < tren.length; i++)
                    FlSpot(i.toDouble(), tren[i].total.toDouble()),
                ],
                isCurved: true,
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryLight],
                ),
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.28),
                      AppColors.primary.withValues(alpha: 0.02),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KategoriChart extends StatelessWidget {
  const _KategoriChart({required this.items});

  final List<KategoriCount> items;

  static const _palette = [
    AppColors.primary,
    Color(0xFF2563EB),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFF06B6D4),
  ];

  @override
  Widget build(BuildContext context) {
    final total = items.fold<int>(0, (sum, e) => sum + e.total);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 48,
                sections: [
                  for (var i = 0; i < items.length; i++)
                    PieChartSectionData(
                      value: items[i].total.toDouble(),
                      color: _palette[i % _palette.length],
                      radius: 56,
                      title: total > 0
                          ? '${((items[i].total / total) * 100).toStringAsFixed(1)}%'
                          : '0.0%',
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _palette[i % _palette.length],
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      items[i].kategori,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _palette[i % _palette.length].withValues(
                        alpha: 0.10,
                      ),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${items[i].total}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: _palette[i % _palette.length],
                      ),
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

enum _SyncedBidangMode { aksiCepat }

class _SyncedBidangAduanList extends ConsumerWidget {
  const _SyncedBidangAduanList({required this.bidangId, required this.mode});
  final int bidangId;
  final _SyncedBidangMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Gabungan Aksi Cepat + Perlu Perhatian: semua menunggu di bidang ini,
    // diurutkan paling lama menunggu di atas
    final filter = switch (mode) {
      _SyncedBidangMode.aksiCepat => TicketFilter(
        bidang: bidangId,
        status: 'menunggu',
      ),
    };

    // Sinkron dengan Aduan: refresh saat ada update
    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (prev, next) {
      final e = next.valueOrNull;
      if (e != null &&
          (e.isTicketUpdated || e.isMessageCreated || e.isTicketCreated)) {
        ref.invalidate(_syncedBidangTicketsProvider(filter));
      }
    });
    ref.listen(ticketCountsControllerProvider, (prev, next) {
      ref.invalidate(_syncedBidangTicketsProvider(filter));
    });
    // Saat kembali ke tab Beranda, fetch ulang agar badge ikut hilang
    ref.listen<int>(homeTabControllerProvider, (prev, next) {
      if (next == 0) {
        ref.invalidate(_syncedBidangTicketsProvider(filter));
      }
    });

    final asyncTickets = ref.watch(_syncedBidangTicketsProvider(filter));

    return asyncTickets.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Gagal memuat: $e',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ),
      data: (tickets) {
        // Urutkan paling lama menunggu di atas (paling mendesak duluan)
        final sorted = [...tickets]
          ..sort((a, b) {
            final at = a.createdAt ?? DateTime.now();
            final bt = b.createdAt ?? DateTime.now();
            return at.compareTo(bt);
          });
        final display = sorted.take(5).toList();
        if (display.isEmpty)
          return const EmptySection(
            message: 'Tidak ada aduan menunggu pada bidang ini.',
          );
        return Column(
          children: [
            for (final t in display)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SyncedBidangTicketCard(
                  ticket: t,
                  onTap: () async {
                    await context.push('/tickets/${t.id}');
                    ref.invalidate(_syncedBidangTicketsProvider(filter));
                    ref.invalidate(ticketCountsControllerProvider);
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

final _syncedBidangTicketsProvider =
    FutureProvider.family<List<Ticket>, TicketFilter>((ref, filter) async {
      final repo = ref.watch(ticketRepositoryProvider);
      final page = await repo.fetchTickets(filter);
      return page.items;
    });

class _SyncedBidangTicketCard extends StatelessWidget {
  const _SyncedBidangTicketCard({required this.ticket, this.onTap});
  final Ticket ticket;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final channelSub =
        ticket.kategori?.namaKategori ?? ticket.currentTim?.namaTim ?? 'Aduan';
    final firstName = ticket.namaPemohon
        .split(' ')
        .firstWhere((e) => e.isNotEmpty, orElse: () => ticket.namaPemohon);
    final preview =
        '$firstName: Halo, saya ingin mengubah password untuk $channelSub, tidak bisa login...';
    final hasBeenRead = ticket.hasRead;
    final isInitialUnread =
        ticket.unreadCount > 0 && !hasBeenRead && ticket.status != 'selesai';
    final showOrange = isInitialUnread;
    return Container(
      decoration: BoxDecoration(
        color: showOrange ? const Color(0xFFFFF7ED) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: showOrange
              ? const Color(0xFFFDBA74)
              : AppColors.outlineVariant,
        ),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap ?? () => context.push('/tickets/${ticket.id}'),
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
                    if (isInitialUnread)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF97316),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'PERLU BALASAN',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.3,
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
                          _elapsedText(ticket.createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: _urgencyFor(ticket.createdAt).color,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _urgencyFor(ticket.createdAt).color
                                .withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: _urgencyFor(ticket.createdAt).color
                                  .withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            _urgencyFor(ticket.createdAt).label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: _urgencyFor(ticket.createdAt).color,
                            ),
                          ),
                        ),
                        if (ticket.unreadCount > 0) ...[
                          const SizedBox(height: 4),
                          Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF97316),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${ticket.unreadCount > 9 ? '9+' : ticket.unreadCount}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  preview,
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
                    for (final label in ticket.labels)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: label.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: label.color.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          label.namaLabel ?? '-',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: label.color,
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

  String _fmtDateSimple(DateTime? d) {
    if (d == null) return '-';
    final l = d.toLocal();
    return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}/${l.year}';
  }
}

class _Urgency {
  const _Urgency(this.label, this.color);
  final String label;
  final Color color;
}

/// Level urgensi dari tiket masuk:
/// <30 mnt Normal, 30-60 mnt Perhatian, 1-3 jam Mendesak, >3 jam Kritis
_Urgency _urgencyFor(DateTime? createdAt) {
  if (createdAt == null) {
    return const _Urgency('Normal', Color(0xFF2563EB));
  }
  final minutes = DateTime.now().difference(createdAt.toLocal()).inMinutes;
  if (minutes >= 180) {
    return const _Urgency('Kritis', Color(0xFFB71C1C));
  }
  if (minutes >= 60) {
    return const _Urgency('Mendesak', Color(0xFFE53935));
  }
  if (minutes >= 30) {
    return const _Urgency('Perhatian', Color(0xFFF57C00));
  }
  return const _Urgency('Normal', Color(0xFF2563EB));
}

String _elapsedText(DateTime? createdAt) {
  if (createdAt == null) return '-';
  final minutes = DateTime.now().difference(createdAt.toLocal()).inMinutes;
  if (minutes < 1) return 'Baru saja';
  if (minutes < 60) return '$minutes mnt';
  final hours = minutes ~/ 60;
  final rem = minutes % 60;
  if (hours < 24) return rem == 0 ? '$hours jam' : '$hours jam $rem mnt';
  return '${minutes ~/ 1440} hari';
}
