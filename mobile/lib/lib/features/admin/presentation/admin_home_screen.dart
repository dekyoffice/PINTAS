import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_theme.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Master Data')),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.48,
        children: [
          _menuCard(
            context,
            icon: Icons.people_outline,
            label: 'Pengguna',
            color: AppColors.primary,
            onTap: () => context.push(RoutePaths.adminUsers),
          ),
          _menuCard(
            context,
            icon: Icons.groups_outlined,
            label: 'Tim',
            color: AppColors.statusDiproses,
            onTap: () => context.push(RoutePaths.adminTims),
          ),
          _menuCard(
            context,
            icon: Icons.account_balance_outlined,
            label: 'Bidang',
            color: AppColors.statusMenunggu,
            onTap: () => context.push(RoutePaths.adminBidang),
          ),
          _menuCard(
            context,
            icon: Icons.category_outlined,
            label: 'Kategori',
            color: AppColors.statusSelesai,
            onTap: () => context.push(RoutePaths.adminCategories),
          ),
          _menuCard(
            context,
            icon: Icons.smart_toy_outlined,
            label: 'Pesan Otomatis',
            color: AppColors.accent,
            onTap: () => context.push(RoutePaths.adminChatbotMessages),
          ),
        ],
      ),
    );
  }

  Widget _menuCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 34),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
