import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../features/admin/models/admin_models.dart';

class MemberTile extends StatelessWidget {
  const MemberTile({super.key, required this.user, this.showTim = false});

  final AdminUser user;
  final bool showTim;

  @override
  Widget build(BuildContext context) {
    final roleLabel = user.role == 'super_admin'
        ? 'Super Admin'
        : 'Anggota Tim';
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          child: Text(
            _initial(user.nama),
            style: const TextStyle(color: AppColors.primary),
          ),
        ),
        title: Text(
          user.nama,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${user.email}\n$roleLabel'
          '${showTim && user.timNama != null ? ' • ${user.timNama}' : ''}',
        ),
        isThreeLine: true,
        trailing: _StatusBadge(active: user.statusAktif),
      ),
    );
  }

  String _initial(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    return parts.first[0].toUpperCase();
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.blue.shade700 : Colors.red.shade600;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        active ? 'Aktif' : 'Nonaktif',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
