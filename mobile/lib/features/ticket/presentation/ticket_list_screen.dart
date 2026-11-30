
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/realtime/realtime_providers.dart';
import '../../../core/realtime/realtime_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/ticket_card.dart';
import '../../../shared/widgets/app_error_view.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../auth/providers/auth_providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../data/ticket_repository.dart';
import '../models/ticket_models.dart';
import '../providers/ticket_providers.dart';
import 'ticket_detail_screen.dart';

class TicketListScreen extends ConsumerStatefulWidget {
  const TicketListScreen({super.key});

  @override
  ConsumerState<TicketListScreen> createState() => _TicketListScreenState();
}

class _TicketListScreenState extends ConsumerState<TicketListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  int _unassignedCount = 0;
  int _mineCount = 0;
  String? _statusFilter;
  String? _sortOrder = 'desc';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _scrollController.addListener(_onScroll);
    // Daftar aduan diperbarui lewat event real-time (websocket), bukan polling.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCounts();
      ref
          .read(ticketListControllerProvider.notifier)
          .applyFilter(const TicketFilter(unassigned: true));
    });
  }

  Future<void> _poll() async {
    if (!mounted) return;
    final state = ref.read(ticketListControllerProvider);
    if (state.isRefreshing) return;
    await ref.read(ticketListControllerProvider.notifier).refresh();
    if (!mounted) return;
    _loadCounts();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    // Reset filter status tiap pindah tab — filter "Menunggu" dari tab
    // Belum Ditugaskan tidak boleh ikut ke tab Saya (tiket take-over
    // berstatus Diproses, jadi tab Saya terlihat kosong).
    if (_statusFilter != null) {
      setState(() => _statusFilter = null);
    }
    _loadCounts();
    _applyCurrentFilter();
  }

  void _applyCurrentFilter() {
    final isAdmin =
        ref.read(authControllerProvider).valueOrNull?.isSuperAdmin ?? false;
    final isMine = !isAdmin && _tabController.index == 1;
    ref
        .read(ticketListControllerProvider.notifier)
        .applyFilter(
          TicketFilter(
            // Super Admin melihat seluruh aduan tanpa filter tab pegawai.
            mine: isMine,
            unassigned: !isAdmin && !isMine,
            status: _statusFilter,
            sort: _sortOrder,
            search: _searchController.text.trim().isEmpty
                ? null
                : _searchController.text.trim(),
          ),
        );
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(ticketListControllerProvider.notifier).loadNextPage();
    }
  }

  void _loadCounts() async {
    try {
      final repo = ref.read(ticketRepositoryProvider);
      final unPage = await repo.fetchTickets(
        const TicketFilter(unassigned: true),
      );
      final miPage = await repo.fetchTickets(const TicketFilter(mine: true));
      if (mounted)
        setState(() {
          _unassignedCount = unPage.meta.total;
          _mineCount = miPage.meta.total;
        });
    } catch (_) {}
  }

  void _search(String query) => _applyCurrentFilter();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ticketListControllerProvider);
    final isAdmin =
        ref.watch(authControllerProvider).valueOrNull?.isSuperAdmin ?? false;
    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (prev, next) {
      final event = next.valueOrNull;
      if (event == null) return;
      if (event.isTicketUpdated || event.isTicketCreated) {
        ref.read(ticketListControllerProvider.notifier).refresh();
        _loadCounts();
      }
    });
    ref.listen<String?>(ticketFilterRequestProvider, (prev, next) {
      if (next == null) return;
      if (next == 'mine') {
        setState(() => _statusFilter = null);
        if (_tabController.index != 1) _tabController.animateTo(1);
        _applyCurrentFilter();
      } else if (next.isNotEmpty) {
        setState(() => _statusFilter = next);
        if (_tabController.index != 0) _tabController.animateTo(0);
        _applyCurrentFilter();
      }
      ref.read(ticketFilterRequestProvider.notifier).clear();
    });
    ref.listen<int>(homeTabControllerProvider, (prev, next) {
      if (next == 1) {
        _loadCounts();
        _applyCurrentFilter();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aduan'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        bottom: isAdmin
            ? PreferredSize(
                preferredSize: const Size.fromHeight(28),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(bottom: 8),
                  alignment: Alignment.center,
                  child: const Text(
                    'Semua aduan · mode lihat saja',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              )
            : TabBar(
                controller: _tabController,
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                tabs: [
                  Tab(text: 'Belum Ditugaskan ($_unassignedCount)'),
                  Tab(text: 'Saya ($_mineCount)'),
                ],
              ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: 'Cari nomor aduan / nama pemohon',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _search('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: PopupMenuButton<String?>(
                    initialValue: _statusFilter ?? 'semua',
                    position: PopupMenuPosition.under,
                    onSelected: (value) {
                      setState(() {
                        _statusFilter = value == 'semua' ? null : value;
                      });
                      _applyCurrentFilter();
                    },
                    itemBuilder: (context) => [
                      _statusMenuItem('Semua', 'semua'),
                      _statusMenuItem('Menunggu', 'menunggu'),
                      _statusMenuItem('Diproses', 'diproses'),
                    ],
                    child: _filterChip(
                      icon: Icons.filter_list,
                      label: _statusLabel(_statusFilter),
                      prefix: 'Filter',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PopupMenuButton<String>(
                    initialValue: _sortOrder,
                    position: PopupMenuPosition.under,
                    onSelected: (value) {
                      setState(() {
                        _sortOrder = value;
                      });
                      _applyCurrentFilter();
                    },
                    itemBuilder: (context) => [
                      _sortMenuItem('Terbaru', 'desc'),
                      _sortMenuItem('Terlama', 'asc'),
                    ],
                    child: _filterChip(
                      icon: Icons.sort,
                      label: _sortOrder == 'asc' ? 'Terlama' : 'Terbaru',
                      prefix: 'Urutkan',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          Expanded(child: _buildBody(state)),
        ],
      ),
    );
  }

  PopupMenuEntry<String?> _statusMenuItem(String label, String value) {
    final selected = value == 'semua'
        ? _statusFilter == null
        : _statusFilter == value;
    return PopupMenuItem<String?>(
      value: value,
      child: Row(
        children: [
          Icon(
            selected ? Icons.check : Icons.radio_button_off,
            size: 18,
            color: selected ? AppColors.primary : Colors.grey,
          ),
          const SizedBox(width: 10),
          Text(label),
        ],
      ),
    );
  }

  PopupMenuEntry<String> _sortMenuItem(String label, String value) {
    final selected = _sortOrder == value;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(
            selected ? Icons.check : Icons.radio_button_off,
            size: 18,
            color: selected ? AppColors.primary : Colors.grey,
          ),
          const SizedBox(width: 10),
          Text(label),
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required IconData icon,
    VoidCallback? onTap,
    String? prefix,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.outlineVariant),
            boxShadow: AppShadows.card,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 14, color: AppColors.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  prefix == null ? label : '$prefix: $label',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _statusLabel(String? status) {
    switch (status) {
      case 'menunggu':
        return 'Menunggu';
      case 'diproses':
        return 'Diproses';
      case 'selesai':
        return 'Selesai';
      default:
        return 'Semua';
    }
  }

  Widget _buildBody(TicketListViewState state) {
    if (state.isFiltering)
      return const AppLogoLoader(
        label: 'Memuat aduan...',
        logoWidthFactor: 0.14,
        logoMinWidth: 44,
        logoMaxWidth: 80,
      );
    if (state.initialError != null && state.items.isEmpty)
      return AppErrorView(
        message: state.initialError!,
        onRetry: () => ref.read(ticketListControllerProvider.notifier).retry(),
      );
    if (state.isLoadingInitial && state.items.isEmpty)
      return const AppLogoLoader(
        label: 'Memuat aduan...',
        logoWidthFactor: 0.14,
        logoMinWidth: 44,
        logoMaxWidth: 80,
      );
    if (state.items.isEmpty)
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox, size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              _tabController.index == 0
                  ? 'Semua aduan sudah ditugaskan'
                  : 'Belum ada aduan yang diambil',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    return Column(
      children: [
        if (state.isRefreshing) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              await ref.read(ticketListControllerProvider.notifier).refresh();
              _loadCounts();
            },
            child: ListView.separated(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: state.items.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index == state.items.length) {
                  if (!state.isLoadingMore && !state.hasMore)
                    return const SizedBox.shrink();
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
                final ticket = state.items[index];
                return _TicketTile(
                  ticket: ticket,
                  isUnassigned: _tabController.index == 0,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TicketDetailScreen(ticketId: ticket.id),
                      ),
                    ).then((_) {
                      ref.read(ticketListControllerProvider.notifier).refresh();
                      _loadCounts();
                    });
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _TicketTile extends StatelessWidget {
  const _TicketTile({
    super.key,
    required this.ticket,
    required this.isUnassigned,
    required this.onTap,
  });

  final Ticket ticket;
  final bool isUnassigned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TicketCard(ticket: ticket, onTap: onTap);
  }
}
