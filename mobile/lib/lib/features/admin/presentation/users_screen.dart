import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/dialog_buttons.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../auth/providers/auth_providers.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class UsersScreen extends ConsumerWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(usersControllerProvider);
    final currentUserId = ref.watch(authControllerProvider).valueOrNull?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengguna')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(RoutePaths.userForm()),
        child: const Icon(Icons.add),
      ),
      body: state.when(
        loading: () => const AppLogoLoader(
          label: 'Memuat data pengguna...',
          logoWidthFactor: 0.14,
          logoMinWidth: 44,
          logoMaxWidth: 80,
        ),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (users) => users.isEmpty
            ? const Center(child: Text('Belum ada pengguna.'))
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: users.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final user = users[index];
                  final isSelf = user.id == currentUserId;
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.12,
                        ),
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
                        '${user.email}\n${_roleLabel(user.role)}'
                        '${user.role != 'super_admin' && user.timNama != null ? ' • ${user.timNama}' : ''}',
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StatusBadge(active: user.statusAktif),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                context.push(RoutePaths.userForm(id: user.id));
                              } else if (value == 'delete') {
                                if (isSelf) {
                                  _toast(
                                    context,
                                    'Tidak dapat menghapus akun sendiri.',
                                  );
                                  return;
                                }
                                _confirmDelete(context, ref, user);
                              } else if (value == 'toggle') {
                                if (isSelf) {
                                  _toast(
                                    context,
                                    'Tidak dapat menonaktifkan akun sendiri.',
                                  );
                                  return;
                                }
                                _confirmToggle(context, ref, user);
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Ubah'),
                              ),
                              if (!isSelf)
                                PopupMenuItem(
                                  value: 'toggle',
                                  child: Text(
                                    user.statusAktif
                                        ? 'Nonaktifkan'
                                        : 'Aktifkan',
                                  ),
                                ),
                              if (!isSelf)
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Hapus'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  String _initial(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    return parts.first[0].toUpperCase();
  }

  String _roleLabel(String role) {
    return role == 'super_admin' ? 'Super Admin' : 'Anggota Tim';
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AdminUser user,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Pengguna'),
        content: Text('Hapus pengguna "${user.nama}"?'),
        actions: [
          const BatalButton(),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ref.read(usersControllerProvider.notifier).removeUser(user.id);
      } catch (e) {
        if (context.mounted) _toast(context, e.toString());
      }
    }
  }

  Future<void> _confirmToggle(
    BuildContext context,
    WidgetRef ref,
    AdminUser user,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          user.statusAktif ? 'Nonaktifkan Pengguna' : 'Aktifkan Pengguna',
        ),
        content: Text(
          '${user.statusAktif ? 'Nonaktifkan' : 'Aktifkan'} akun "${user.nama}"? '
          '${user.statusAktif ? 'Akun tidak dapat login selama dinonaktifkan.' : ''}',
        ),
        actions: [
          const BatalButton(),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: user.statusAktif
                  ? AppColors.danger
                  : AppColors.statusSelesai,
              foregroundColor: Colors.white,
            ),
            child: Text(user.statusAktif ? 'Nonaktifkan' : 'Aktifkan'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ref
            .read(usersControllerProvider.notifier)
            .setActive(user.id, !user.statusAktif);
      } catch (e) {
        if (context.mounted) _toast(context, e.toString());
      }
    }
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
