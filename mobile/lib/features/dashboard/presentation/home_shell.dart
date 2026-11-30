import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../features/archive/presentation/archive_screen.dart';
import '../../../features/dashboard/presentation/dashboard_screen.dart';
import '../../../features/profile/presentation/profile_screen.dart';
import '../../../features/statistics/presentation/statistics_screen.dart';
import '../../../features/ticket/presentation/ticket_list_screen.dart';
import '../../../features/ticket/providers/ticket_counts_provider.dart';
import '../../../features/ticket/providers/ticket_providers.dart';
import '../providers/dashboard_providers.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  static const _screens = [
    DashboardScreen(),
    TicketListScreen(),
    ArchiveScreen(),
    StatisticsScreen(),
    ProfileScreen(),
  ];

  Timer? _badgeTimer;

  @override
  void initState() {
    super.initState();
    // Sama seperti web: jumlah aduan pada menu diperbarui tiap 30 detik.
    _badgeTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        ref.read(ticketBadgeControllerProvider.notifier).refresh();
      }
    });
  }

  @override
  void dispose() {
    _badgeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(homeTabControllerProvider);
    // Badge menu Aduan berlaku untuk pegawai maupun super admin.
    final badgeCount = ref.watch(ticketBadgeControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: index, children: _screens),
      bottomNavigationBar: _ModernNavBar(
        currentIndex: index,
        totalTickets: badgeCount,
        onTap: (i) {
          if (i == 1) {
            ref.read(ticketListControllerProvider.notifier).refresh();
            ref.read(ticketCountsControllerProvider.notifier).refresh();
          }
          ref.read(homeTabControllerProvider.notifier).setIndex(i);
        },
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.icon, this.activeIcon, this.label);
  final IconData icon;
  final IconData activeIcon;
  final String label;
}

class _ModernNavBar extends StatelessWidget {
  const _ModernNavBar({
    required this.currentIndex,
    required this.totalTickets,
    required this.onTap,
  });

  final int currentIndex;
  final int totalTickets;
  final ValueChanged<int> onTap;

  static const _items = [
    _NavItem(Icons.dashboard_outlined, Icons.dashboard, 'Beranda'),
    _NavItem(Icons.feedback_outlined, Icons.feedback, 'Aduan'),
    _NavItem(Icons.archive_outlined, Icons.archive, 'Arsip'),
    _NavItem(Icons.bar_chart_outlined, Icons.bar_chart, 'Statistik'),
    _NavItem(Icons.person_outline, Icons.person, 'Profil'),
  ];

  // ── Modern floating nav metrics ──
  static const _cornerRadius = 28.0;
  static const _barHeight = 62.0;
  static const _protrude = 8.0; // seberapa tinggi lingkaran aktif menonjol
  static const _circleRadius =
      22.0; // diameter 44 — proporsional & tidak kebesaran
  static const _iconSize = 22.0;
  static const _notchExtra =
      6.0; // notch sedikit lebih besar agar menyatu halus

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        // margin kiri-kanan konsisten, bawah proporsional
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: SizedBox(
          height: _protrude + _barHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemW = constraints.maxWidth / _items.length;
              final centersX = List.generate(
                _items.length,
                (i) => itemW * (i + 0.5),
              );
              final activeCenterX = centersX[currentIndex];
              final activeItem = _items[currentIndex];

              // Icon & label inaktif dibuat berdekatan (gap ~6-8), baseline label sama dengan aktif yang sudah pas.
              final labelTop = _circleRadius * 2 + 8;
              final inactiveIconCY = _barTop + (_barHeight - 14) / 2 + 1;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Bar floating dengan notch halus yang menyatu
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _NavBarPainter(
                        activeCenterX: activeCenterX,
                        circleRadius: _circleRadius,
                        notchRadius: _circleRadius + _notchExtra,
                        barTop: _barTop,
                        barHeight: _barHeight,
                      ),
                    ),
                  ),
                  // Item menu — spacing sama rata, icon & label konsisten
                  Positioned.fill(
                    child: Row(
                      children: List.generate(_items.length, (i) {
                        final item = _items[i];
                        final selected = i == currentIndex;
                        return Expanded(
                          child: InkWell(
                            onTap: () => onTap(i),
                            borderRadius: BorderRadius.circular(_cornerRadius),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Icon inaktif — posisi vertikal konsisten di tengah kolom
                                if (!selected)
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    top: inactiveIconCY - _iconSize / 2,
                                    height: _iconSize,
                                    child: Center(
                                      child: Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          Icon(
                                            item.icon,
                                            color: const Color(0xFF64748B),
                                            size: _iconSize,
                                          ),
                                          if (i == 1 && totalTickets > 0)
                                            Positioned(
                                              top: -7,
                                              right: -10,
                                              child: _BadgeDot(
                                                text: totalTickets > 99
                                                    ? '99+'
                                                    : '$totalTickets',
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                // Label — baseline sama, jarak icon-label konsisten
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  top: labelTop,
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 200),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      letterSpacing: 0.15,
                                      height: 1,
                                      color: selected
                                          ? AppColors.primary
                                          : const Color(0xFF64748B),
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                    child: Text(
                                      item.label,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  // Lingkaran aktif — sedikit menonjol, ukuran proporsional, animasi halus
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    left: activeCenterX - _circleRadius,
                    top: 0,
                    width: _circleRadius * 2,
                    height: _circleRadius * 2,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.primary, AppColors.primaryDark],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.32),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          activeItem.activeIcon,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // Tepi atas bar (area tonjolan lingkaran aktif)
  static const _barTop = _protrude;
}

class _NavBarPainter extends CustomPainter {
  _NavBarPainter({
    required this.activeCenterX,
    required this.circleRadius,
    required this.notchRadius,
    required this.barTop,
    required this.barHeight,
  });

  final double activeCenterX;
  final double circleRadius;
  final double notchRadius;
  final double barTop;
  final double barHeight;

  static const _borderColor = Color(0xFFE9EDF2);
  static const _cornerRadius = 28.0;

  @override
  void paint(Canvas canvas, Size size) {
    // Lingkaran aktif: top di y=0, center di y=circleRadius, menonjol _protrude
    // di atas bar. Notch sedikit lebih besar dari lingkaran agar lengkungan
    // kiri-kanan menyatu smooth — tidak terlihat ditempel.
    final circleCenterY = circleRadius;

    final barRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, barTop, size.width, size.height - barTop),
      const Radius.circular(_cornerRadius),
    );

    final notch = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(activeCenterX, circleCenterY),
          radius: notchRadius,
        ),
      );

    final path = Path.combine(
      PathOperation.difference,
      Path()..addRRect(barRect),
      notch,
    );

    // Shadow sangat halus — modern & tidak berat
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.07), 16, true);
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.04), 4, true);

    canvas.drawPath(path, Paint()..color = Colors.white);

    canvas.drawPath(
      path,
      Paint()
        ..color = _borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );
  }

  @override
  bool shouldRepaint(covariant _NavBarPainter oldDelegate) =>
      oldDelegate.activeCenterX != activeCenterX ||
      oldDelegate.circleRadius != circleRadius ||
      oldDelegate.notchRadius != notchRadius ||
      oldDelegate.barTop != barTop ||
      oldDelegate.barHeight != barHeight;
}

class _BadgeDot extends StatelessWidget {
  const _BadgeDot({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      constraints: const BoxConstraints(minWidth: 18),
      decoration: BoxDecoration(
        color: const Color(0xFFE53935),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
