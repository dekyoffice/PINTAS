import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/realtime/realtime_providers.dart';
import '../../../core/realtime/realtime_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/user.dart';
import '../../../shared/widgets/app_error_view.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../admin/models/admin_models.dart';
import '../../admin/providers/admin_providers.dart';
import '../../auth/providers/auth_providers.dart';

import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../notification/providers/notification_provider.dart';
import '../../ticket/providers/ticket_counts_provider.dart';
import '../../ticket/data/ticket_repository.dart';
import '../../ticket/models/ticket_models.dart';
import '../../ticket/providers/ticket_providers.dart';
import '../models/dashboard_models.dart';
import '../providers/dashboard_providers.dart';
import 'dashboard_bidang_screen.dart';
import 'dashboard_widgets.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Timer? _refreshDebounce;

  @override
  void initState() {
    super.initState();
    // Ringkasan diperbarui lewat event real-time (websocket), bukan polling.
  }

  @override
  void dispose() {
    _refreshDebounce?.cancel();
    super.dispose();
  }

  void _scheduleRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 700), () {
      if (mounted) {
        ref.read(dashboardOverviewControllerProvider.notifier).refresh();
      }
    });
  }

  void _openTicketsByStatus(String status) {
    if (status == 'selesai') {
      ref.read(homeTabControllerProvider.notifier).setIndex(2);
      return;
    }
    ref.read(ticketFilterRequestProvider.notifier).request(status);
    ref.read(homeTabControllerProvider.notifier).setIndex(1);
  }

  void _openMyTickets() {
    ref.read(ticketFilterRequestProvider.notifier).request('mine');
    ref.read(homeTabControllerProvider.notifier).setIndex(1);
  }

  void _openStatistics() {
    ref.read(homeTabControllerProvider.notifier).setIndex(3);
  }

  void _openBidang(BidangSummary bidang) {
    final user = ref.read(authControllerProvider).valueOrNull;
    final allowed = user?.isSuperAdmin == true || user?.bidangId == bidang.id;
    if (!allowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anda hanya dapat mengakses dashboard bidang Anda.'),
        ),
      );
      return;
    }
    ref.read(selectedBidangIdProvider.notifier).select(bidang.id);
    ref.read(dashboardModeControllerProvider.notifier).showBidang();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final state = ref.watch(dashboardOverviewControllerProvider);
    final mode = ref.watch(dashboardModeControllerProvider);

    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (prev, next) {
      final event = next.valueOrNull;
      if (event == null) return;
      if (event.isTicketCreated ||
          event.isTicketUpdated ||
          event.isMessageCreated) {
        _scheduleRefresh();
      }
    });

    // Saat kembali ke tab Beranda, muat ulang ringkasan kartu agar angka
    // (Menunggu/Diproses/dll.) selalu sinkron dengan menu Aduan.
    ref.listen<int>(homeTabControllerProvider, (prev, next) {
      if (next == 0 && prev != null && prev != 0) {
        ref.read(dashboardOverviewControllerProvider.notifier).refresh();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                    value: 0,
                    label: Text('Utama'),
                    icon: Icon(Icons.dashboard_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text('Bidang'),
                    icon: Icon(Icons.layers_outlined, size: 18),
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (selection) {
                  final controller = ref.read(
                    dashboardModeControllerProvider.notifier,
                  );
                  if (selection.first == 0) {
                    controller.showUtama();
                  } else {
                    controller.showBidang();
                  }
                },
                showSelectedIcon: false,
                expandedInsets: EdgeInsets.zero,
              ),
            ),
            Expanded(
              child: mode == 0
                  ? _buildBody(user, state)
                  : _buildBidangView(user),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBidangView(User? user) {
    final bidangList =
        ref.watch(referenceListsProvider).valueOrNull?.bidang ??
        const <AdminBidang>[];
    final allowed = (user?.isSuperAdmin ?? false)
        ? bidangList
        : bidangList.where((b) => b.id == user?.bidangId).toList();
    final selected = ref.watch(selectedBidangIdProvider);
    final effectiveId =
        selected ?? (allowed.isNotEmpty ? allowed.first.id : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (user?.isSuperAdmin ?? false)
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                for (final b in allowed)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(b.namaBidang),
                      selected: b.id == effectiveId,
                      onSelected: (_) => ref
                          .read(selectedBidangIdProvider.notifier)
                          .select(b.id),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: effectiveId == null
              ? const AppErrorView(message: 'Belum ada bidang.')
              : DashboardBidangScreen(bidangId: effectiveId),
        ),
      ],
    );
  }

  Widget _buildBody(User? user, DashboardOverviewState state) {
    if (state.isLoadingInitial && state.data == null) {
      return const AppLogoLoader(
        label: 'Memuat beranda...',
        logoWidthFactor: 0.14,
        logoMinWidth: 44,
        logoMaxWidth: 80,
      );
    }

    final data = state.data;
    if (data == null) {
      return AppErrorView(
        message: state.error ?? 'Gagal memuat dashboard.',
        onRetry: () =>
            ref.read(dashboardOverviewControllerProvider.notifier).retry(),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: Colors.white,
      onRefresh: () =>
          ref.read(dashboardOverviewControllerProvider.notifier).refresh(),
      child: ListView(
        key: const PageStorageKey('dashboard_utama_list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          if (state.isRefreshing)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: const LinearProgressIndicator(minHeight: 3),
              ),
            ),
          _DashboardHeader(user: user),
          const SizedBox(height: 18),
          _SummarySection(
            summary: data.summary,
            selesaiHariIni: data.selesaiHariIni,
            tiketSayaCount: data.tiketSayaCount,
            onTapStatus: _openTicketsByStatus,
            onTapMyTickets: _openMyTickets,
          ),
          // Antrian Tiket — info tiket mengantre belum di-take over.
          // Hanya informasi, tidak membuka halaman chat (buka via menu Aduan).
          SectionHeader(
            title: 'Antrian Aduan',
            subtitle: 'Aduan mengantre yang belum diambil petugas',
            actionLabel: 'Lihat Semua',
            onAction: () => _openTicketsByStatus('menunggu'),
          ),
          _SyncedAduanList(mode: _SyncedMode.aksiCepat),
          SectionHeader(
            title: 'Aduan Saya',
            subtitle: 'Sedang Anda tangani',
            actionLabel: 'Lihat',
            onAction: () {
              ref.read(homeTabControllerProvider.notifier).setIndex(1);
            },
          ),
          _SyncedAduanList(mode: _SyncedMode.tiketSaya),
          SectionHeader(
            title: 'Aduan Dialihkan',
            subtitle: 'Dialihkan ke tim Anda',
            actionLabel: 'Lihat',
            onAction: () {
              ref.read(homeTabControllerProvider.notifier).setIndex(1);
            },
          ),
          if (data.tiketDialihkan.isEmpty)
            const EmptySection(message: 'Tidak ada aduan dialihkan.')
          else
            for (final item in data.tiketDialihkan) TransferTile(item: item),
          SectionHeader(
            title: 'Ringkasan Bidang',
            subtitle: 'Statistik per bidang',
          ),
          _BidangSection(items: data.ringkasanBidang, onTap: _openBidang),
          SectionHeader(
            title: 'Tren Permohonan',
            subtitle: '7 hari terakhir',
            actionLabel: 'Statistik',
            onAction: _openStatistics,
          ),
          _TrendChart(tren: data.tren),
        ],
      ),
    );
  }
}

class _DashboardHeader extends ConsumerWidget {
  const _DashboardHeader({super.key, required this.user});

  final User? user;

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tim = user?.tim;
    final unread = ref.watch(unreadNotificationCountProvider);
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00339C), Color(0xFF002778), Color(0xFF00205C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Dekorasi halus
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 30,
            bottom: -20,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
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
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white,
                        child: Text(
                          (user?.nama ?? 'P').trim().isEmpty
                              ? 'P'
                              : (user!.nama.trim()[0].toUpperCase()),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greeting,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.nama ?? 'Pegawai',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (tim != null && tim.isNotEmpty)
                            Text(
                              tim,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Notifikasi — akses cepat tanpa tambah bottom nav
                        Material(
                          color: Colors.white.withValues(alpha: 0.14),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => context.push(RoutePaths.notifications),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Icon(
                                    Icons.notifications_none_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                if (unread > 0)
                                  Positioned(
                                    right: 2,
                                    top: 2,
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: unread > 9 ? 4 : 0,
                                        vertical: 1,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEF4444),
                                        borderRadius: BorderRadius.circular(99),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.2,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        unread > 9 ? '9+' : '$unread',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          height: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF38BDF6),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0xFF38BDF6),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Online',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          AppConstants.instansiLogo,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              AppConstants.instansiNama,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              AppConstants.instansiProvinsi,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
        ],
      ),
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.summary,
    required this.selesaiHariIni,
    required this.tiketSayaCount,
    required this.onTapStatus,
    required this.onTapMyTickets,
  });

  final DashboardSummary summary;
  final int selesaiHariIni;
  final int tiketSayaCount;
  final ValueChanged<String> onTapStatus;
  final VoidCallback onTapMyTickets;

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
          value: summary.tiketBaru,
          icon: Icons.hourglass_top_rounded,
          color: AppColors.statusMenunggu,
          onTap: () => onTapStatus('menunggu'),
        ),
        _SummaryCard(
          label: 'Aduan Saya',
          value: tiketSayaCount,
          icon: Icons.assignment_rounded,
          color: AppColors.primary,
          onTap: onTapMyTickets,
        ),
        _SummaryCard(
          label: 'Diproses',
          value: summary.tiketDiproses,
          icon: Icons.sync_rounded,
          color: AppColors.statusDiproses,
          onTap: () => onTapStatus('diproses'),
        ),
        _SummaryCard(
          label: 'Selesai Hari Ini',
          value: selesaiHariIni,
          icon: Icons.verified_rounded,
          color: AppColors.statusSelesai,
          onTap: () => onTapStatus('selesai'),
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
    required this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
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
                        color: color.withValues(alpha: 0.10),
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
                      child: Icon(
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
                const SizedBox(height: 3),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BidangSection extends StatelessWidget {
  const _BidangSection({required this.items, required this.onTap});

  final List<BidangSummary> items;
  final ValueChanged<BidangSummary> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const EmptySection(message: 'Belum ada data bidang.');
    }
    return Column(
      children: [
        for (final bidang in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.outlineVariant),
                boxShadow: AppShadows.card,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onTap(bidang),
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.primary.withValues(alpha: 0.14),
                                    AppColors.primary.withValues(alpha: 0.06),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.layers_rounded,
                                size: 20,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                bidang.namaBidang,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(
                                  alpha: 0.08,
                                ),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${bidang.total}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'aduan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceVariant,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _StatusChip(
                              count: bidang.baru,
                              label: 'Menunggu',
                              color: AppColors.statusMenunggu,
                            ),
                            const SizedBox(width: 8),
                            _StatusChip(
                              count: bidang.diproses,
                              label: 'Diproses',
                              color: AppColors.statusDiproses,
                            ),
                            const SizedBox(width: 8),
                            _StatusChip(
                              count: bidang.selesai,
                              label: 'Selesai',
                              color: AppColors.statusSelesai,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.count,
    required this.label,
    required this.color,
  });

  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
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
        border: Border.all(color: AppColors.outlineVariant),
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
                    if (index < 0 || index >= tren.length) {
                      return const SizedBox.shrink();
                    }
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

enum _SyncedMode { aksiCepat, perluPerhatian, tiketSaya }

class _SyncedAduanList extends ConsumerWidget {
  const _SyncedAduanList({required this.mode});
  final _SyncedMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Aksi Cepat: semua tiket berjalan (belum selesai) yang belum di-take over.
    // Tanpa filter status agar menunggu/diproses/belum_dikategorikan ikut tampil.
    final filter = switch (mode) {
      _SyncedMode.aksiCepat => const TicketFilter(unassigned: true),
      _SyncedMode.perluPerhatian => const TicketFilter(status: 'menunggu'),
      _SyncedMode.tiketSaya => const TicketFilter(mine: true),
    };

    // Sinkron: jika ada update tiket/pesan (misal dibaca di Aduan), refresh otomatis
    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (prev, next) {
      final event = next.valueOrNull;
      if (event != null &&
          (event.isTicketUpdated ||
              event.isMessageCreated ||
              event.isTicketCreated)) {
        ref.invalidate(_syncedTicketsProvider(filter));
      }
    });
    // Juga listen perubahan hitungan tiket (yang di-refresh setelah baca chat)
    ref.listen(ticketCountsControllerProvider, (prev, next) {
      ref.invalidate(_syncedTicketsProvider(filter));
    });
    // Saat kembali ke tab Beranda (misal habis baca chat di Aduan),
    // fetch ulang agar badge angka ikut hilang seperti di Aduan
    ref.listen<int>(homeTabControllerProvider, (prev, next) {
      if (next == 0) {
        ref.invalidate(_syncedTicketsProvider(filter));
      }
    });

    final asyncTickets = ref.watch(_syncedTicketsProvider(filter));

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
        // Tampilkan max 3 untuk dashboard biar tidak terlalu panjang, tapi data sumber sama dengan Aduan
        final display = tickets.take(3).toList();
        if (display.isEmpty) {
          final msg = switch (mode) {
            _SyncedMode.aksiCepat => 'Tidak ada aduan baru.',
            _SyncedMode.perluPerhatian => 'Semua aduan terpantau baik.',
            _SyncedMode.tiketSaya => 'Belum ada aduan untuk Anda.',
          };
          final ic = mode == _SyncedMode.perluPerhatian
              ? Icons.verified_outlined
              : Icons.inbox_rounded;
          return EmptySection(message: msg, icon: ic);
        }
        return Column(
          children: [
            for (final t in display)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SyncedTicketCard(
                  ticket: t,
                  // Beranda hanya info: tap mengarah ke menu Aduan, bukan halaman chat
                  onTap: () {
                    ref.read(homeTabControllerProvider.notifier).setIndex(1);
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

final _syncedTicketsProvider =
    FutureProvider.family<List<Ticket>, TicketFilter>((ref, filter) async {
      final repo = ref.watch(ticketRepositoryProvider);
      final page = await repo.fetchTickets(filter);
      return page.items;
    });

class _SyncedTicketCard extends StatelessWidget {
  const _SyncedTicketCard({required this.ticket, this.onTap});
  final Ticket ticket;
  final VoidCallback? onTap;

  Color _statusDot(String status) {
    switch (status) {
      case 'menunggu':
        return const Color(0xFFF97316);
      case 'diproses':
        return const Color(0xFF2563EB);
      case 'selesai':
        return AppColors.statusSelesai;
      default:
        return AppColors.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Beranda utama: info ringkas saja, tanpa kolom tiket lengkap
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
          onTap: onTap ?? () => context.push('/tickets/${ticket.id}'),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _statusDot(ticket.status),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#${ticket.nomorTiket}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${ticket.namaPemohon} • ${_statusText(ticket.status)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (ticket.unreadCount > 0) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF97316),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${ticket.unreadCount > 9 ? '9+' : ticket.unreadCount}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textTertiary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _statusText(String status) {
    switch (status) {
      case 'menunggu':
        return 'Menunggu';
      case 'diproses':
        return 'Diproses';
      case 'selesai':
        return 'Selesai';
      default:
        return status;
    }
  }
}
