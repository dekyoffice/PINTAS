import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/dialog_buttons.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class BidangScreen extends ConsumerWidget {
  const BidangScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bidangControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Bidang')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(context, ref),
        child: const Icon(Icons.add),
      ),
      body: state.when(
        loading: () => const AppLogoLoader(
          label: 'Memuat data bidang...',
          logoWidthFactor: 0.14,
          logoMinWidth: 44,
          logoMaxWidth: 80,
        ),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (bidangs) => bidangs.isEmpty
            ? const Center(child: Text('Belum ada bidang.'))
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: bidangs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final bidang = bidangs[index];
                  return Card(
                    child: ListTile(
                      onTap: () => context.push(
                        RoutePaths.bidangDetail(bidang.id),
                        extra: bidang.namaBidang,
                      ),
                      leading: Icon(
                        Icons.account_balance_outlined,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        bidang.namaBidang,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('${bidang.jumlahTim} tim'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            _showForm(context, ref, bidang: bidang);
                          } else if (value == 'delete') {
                            _confirmDelete(context, ref, bidang);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text('Ubah')),
                          PopupMenuItem(value: 'delete', child: Text('Hapus')),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _showForm(
    BuildContext context,
    WidgetRef ref, {
    AdminBidang? bidang,
  }) async {
    final controller = TextEditingController(text: bidang?.namaBidang ?? '');
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(bidang == null ? 'Tambah Bidang' : 'Ubah Bidang'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nama Bidang',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          const BatalButton(),
          FilledButton(
            onPressed: () async {
              final nama = controller.text.trim();
              if (nama.isEmpty) return;
              Navigator.pop(dialogContext, true);
              try {
                final notifier = ref.read(bidangControllerProvider.notifier);
                if (bidang == null) {
                  await notifier.addBidang(nama);
                } else {
                  await notifier.editBidang(bidang.id, nama);
                }
              } on ApiException catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.message)));
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AdminBidang bidang,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Bidang'),
        content: Text('Hapus bidang "${bidang.namaBidang}"?'),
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
        await ref
            .read(bidangControllerProvider.notifier)
            .removeBidang(bidang.id);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
  }
}
