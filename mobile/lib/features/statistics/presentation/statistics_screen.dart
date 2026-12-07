import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../dashboard/models/dashboard_models.dart';
import '../../dashboard/providers/dashboard_providers.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(statisticsControllerProvider),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(statisticsControllerProvider),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: const [StatisticsContent()],
        ),
      ),
    );
  }
}

/// Bagian statistik untuk ditempatkan di bagian paling bawah halaman Arsip.
class StatisticsSection extends ConsumerWidget {
  const StatisticsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Statistik Aduan',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Muat ulang statistik',
              icon: const Icon(Icons.refresh_rounded, size: 20),
              onPressed: () => ref.invalidate(statisticsControllerProvider),
            ),
          ],
        ),
        const Text(
          'Tren, kategori, dan performa tim',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        const StatisticsContent(padding: EdgeInsets.zero),
      ],
    );
  }
}

/// Isi statistik tanpa Scaffold agar bisa disematkan di halaman lain.
class StatisticsContent extends ConsumerWidget {
  const StatisticsContent({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 24),
  });

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statistics = ref.watch(statisticsControllerProvider);

    return statistics.when(
      loading: () => Padding(
        padding: padding,
        child: const SizedBox(
          height: 180,
          child: AppLogoLoader(
            label: 'Memuat statistik...',
            logoWidthFactor: 0.14,
            logoMinWidth: 44,
            logoMaxWidth: 80,
          ),
        ),
      ),
      error: (error, _) => Padding(
        padding: padding,
        child: _StatsError(
          message: error.toString(),
          onRetry: () => ref.invalidate(statisticsControllerProvider),
        ),
      ),
      data: (data) {
        return Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionTitle('Tren Aduan'),
              _TrendChart(
                daily: data.daily,
                weekly: data.weekly,
                monthly: data.monthly,
                yearly: data.yearly,
              ),
              const SizedBox(height: 20),
              _SectionTitle('Per Kategori'),
              _CategoryChart(categories: data.categories),
              const SizedBox(height: 20),
              _SectionTitle('Performa Tim'),
              _RankingList(items: data.teams),
              const SizedBox(height: 20),
              _SectionTitle('Performa Pegawai'),
              _RankingList(items: data.users),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _StatsError extends StatelessWidget {
  const _StatsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.cloud_off, size: 42, color: Colors.grey),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class StatisticsPanel extends ConsumerWidget {
  const StatisticsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statistics = ref.watch(statisticsControllerProvider);
    return statistics.when(
      loading: () => const AppLogoLoader(
        label: 'Memuat statistik...',
        logoWidthFactor: 0.14,
        logoMinWidth: 44,
        logoMaxWidth: 80,
      ),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(error.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(statisticsControllerProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      ),
      data: (data) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle('Tren Aduan'),
          _TrendChart(
            daily: data.daily,
            weekly: data.weekly,
            monthly: data.monthly,
            yearly: data.yearly,
          ),
          const SizedBox(height: 20),
          _SectionTitle('Per Kategori'),
          _CategoryChart(categories: data.categories),
          const SizedBox(height: 20),
          _SectionTitle('Performa Tim'),
          _RankingList(items: data.teams),
          const SizedBox(height: 20),
          _SectionTitle('Performa Pegawai'),
          _RankingList(items: data.users),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

enum _StatsPeriod { harian, mingguan, bulanan, tahunan }

extension on _StatsPeriod {
  String get label => switch (this) {
    _StatsPeriod.harian => 'Hari',
    _StatsPeriod.mingguan => 'Minggu',
    _StatsPeriod.bulanan => 'Bulan',
    _StatsPeriod.tahunan => 'Tahun',
  };
}

class _TrendChart extends StatefulWidget {
  const _TrendChart({
    required this.daily,
    required this.weekly,
    required this.monthly,
    required this.yearly,
  });

  final List<DailyTotal> daily;
  final List<WeeklyTotal> weekly;
  final List<MonthlyTotal> monthly;
  final List<YearlyTotal> yearly;

  @override
  State<_TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<_TrendChart> {
  _StatsPeriod _period = _StatsPeriod.bulanan;
  int _selectedBarGroup = -1;

  List<({String label, int total})> _items() {
    switch (_period) {
      case _StatsPeriod.harian:
        return [
          for (final e in widget.daily)
            (label: _shortDate(e.tanggal), total: e.total),
        ];
      case _StatsPeriod.mingguan:
        return [
          for (final e in widget.weekly)
            (label: _shortDate(e.minggu), total: e.total),
        ];
      case _StatsPeriod.bulanan:
        return [
          for (final e in widget.monthly)
            (label: _monthLabel(e.bulan), total: e.total),
        ];
      case _StatsPeriod.tahunan:
        return [
          for (final e in widget.yearly) (label: e.tahun, total: e.total),
        ];
    }
  }

  String _shortDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month';
  }

  String _monthLabel(String bulan) {
    final parts = bulan.split('-');
    return parts.length == 2 ? '${parts[1]}/${parts[0].substring(2)}' : bulan;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items();
    if (items.isEmpty) return const _EmptyCard();

    final maxTotal = items.fold<int>(
      1,
      (max, e) => e.total > max ? e.total : max,
    );
    final step = (items.length / 10).ceil().clamp(1, items.length).toInt();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<_StatsPeriod>(
              segments: [
                for (final p in _StatsPeriod.values)
                  ButtonSegment(value: p, label: Text(p.label)),
              ],
              selected: {_period},
              onSelectionChanged: (selection) =>
                  setState(() => _period = selection.first),
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
            ),
            const SizedBox(height: 16),
            SizedBox(height: 220, child: _buildBarChart(items, maxTotal, step)),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart(
    List<({String label, int total})> items,
    int maxTotal,
    int step,
  ) {
    // Tick Y integer saja, maksimal ~4 garis supaya bersih.
    final yInterval = (maxTotal / 4).ceil().clamp(1, 1000);
    final maxY = ((maxTotal / yInterval) + 1) * yInterval;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY.toDouble(),
        barTouchData: BarTouchData(
          // Hover / sentuh langsung menampilkan nilai; tetap tampil
          // setelah jari diangkat.
          touchCallback: (event, response) {
            if (event is FlPointerExitEvent) return;
            final idx = response?.spot?.touchedBarGroupIndex ?? -1;
            if (idx != -1 && idx != _selectedBarGroup) {
              setState(() => _selectedBarGroup = idx);
            }
          },
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.primary,
            getTooltipItem: (_, __, rod, ___) => BarTooltipItem(
              '${rod.toY.toInt()} aduan',
              const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (v, _) {
                final n = v.round();
                if ((v - n).abs() > 0.001) return const SizedBox.shrink();
                if (n % yInterval != 0) return const SizedBox.shrink();
                return Text(
                  '$n',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textTertiary,
                    fontWeight: FontWeight.w500,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= items.length) {
                  return const SizedBox.shrink();
                }
                if (index % step != 0) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    items[index].label,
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
          horizontalInterval: yInterval.toDouble(),
          getDrawingHorizontalLine: (_) =>
              FlLine(color: AppColors.outlineVariant, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        barGroups: [
          for (var i = 0; i < items.length; i++)
            BarChartGroupData(
              x: i,
              showingTooltipIndicators: _selectedBarGroup == i ? [0] : [],
              barRods: [
                BarChartRodData(
                  toY: items[i].total.toDouble(),
                  width: _period == _StatsPeriod.harian ? 8 : 16,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryLight],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CategoryChart extends StatelessWidget {
  const _CategoryChart({required this.categories});

  final List<dynamic> categories;

  static const _colors = [
    AppColors.primary,
    Color(0xFF2563EB),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFF06B6D4),
    Color(0xFF64748B),
  ];

  @override
  Widget build(BuildContext context) {
    final items = [...categories]
      ..sort(
        (a, b) => ((b as dynamic).total as int? ?? 0).compareTo(
          (a as dynamic).total as int? ?? 0,
        ),
      );
    if (items.isEmpty) return const _EmptyCard();

    final grand = items.fold<int>(
      0,
      (sum, e) => sum + ((e as dynamic).total as int? ?? 0),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Total',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  '$grand aduan',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < items.length; i++) ...[
              _CategoryBar(
                name: (items[i] as dynamic).name as String? ?? '-',
                value: (items[i] as dynamic).total as int? ?? 0,
                grand: grand,
                color: _colors[i % _colors.length],
              ),
              if (i != items.length - 1) const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.name,
    required this.value,
    required this.grand,
    required this.color,
  });

  final String name;
  final int value;
  final int grand;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final percent = grand > 0 ? (value / grand * 100) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${percent.toStringAsFixed(0)}%',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            // Panjang bar mengikuti porsi terhadap total, bukan nilai
            // maksimum, supaya 50% benar-benar tampil setengah lebar.
            value: grand > 0 ? (value / grand).clamp(0.0, 1.0) : 0.0,
            minHeight: 8,
            backgroundColor: AppColors.outlineVariant,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _RankingList extends StatelessWidget {
  const _RankingList({required this.items});

  final List<dynamic> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const _EmptyCard();

    final sorted = [...items]
      ..sort((a, b) => (b.total as int? ?? 0).compareTo(a.total as int? ?? 0));

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            for (var i = 0; i < sorted.length; i++)
              ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                title: Text(
                  (sorted[i] as dynamic).name as String,
                  style: const TextStyle(fontSize: 14),
                ),
                trailing: Text(
                  '${(sorted[i] as dynamic).total as int? ?? 0} aduan',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('Belum ada data')),
      ),
    );
  }
}
