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

class TimsScreen extends ConsumerWidget {
  const TimsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(timsControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tim')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(context, ref),
        child: const Icon(Icons.add),
      ),
      body: state.when(
        loading: () => const AppLogoLoader(
          label: 'Memuat data tim...',
          logoWidthFactor: 0.14,
          logoMinWidth: 44,
          logoMaxWidth: 80,
        ),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (tims) => tims.isEmpty
            ? const Center(child: Text('Belum ada tim.'))
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: tims.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final tim = tims[index];
                  return Card(
                    child: ListTile(
                      onTap: () => context.push(
                        RoutePaths.timDetail(tim.id),
                        extra: tim.namaTim,
                      ),
                      leading: Icon(
                        Icons.groups_outlined,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        tim.namaTim,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${tim.bidangNama ?? 'Tanpa bidang'}\n'
                        '${tim.jumlahAnggota} anggota'
                        '${tim.deskripsi != null && tim.deskripsi!.isNotEmpty ? ' • ${tim.deskripsi}' : ''}',
                      ),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            _showForm(context, ref, tim: tim);
                          } else if (value == 'delete') {
                            _confirmDelete(context, ref, tim);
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
    AdminTim? tim,
  }) async {
    final references = await ref.read(referenceListsProvider.future);
    if (!context.mounted) return;
    final namaController = TextEditingController(text: tim?.namaTim ?? '');
    final deskripsiController = TextEditingController(
      text: tim?.deskripsi ?? '',
    );
    int? bidangId = tim?.bidangId;

    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(tim == null ? 'Tambah Tim' : 'Ubah Tim'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: namaController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Tim',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: deskripsiController,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi (opsional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: bidangId,
                  decoration: const InputDecoration(
                    labelText: 'Bidang',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Tidak ada'),
                    ),
                    ...references.bidang.map(
                      (b) => DropdownMenuItem(
                        value: b.id,
                        child: Text(b.namaBidang),
                      ),
                    ),
                  ],
                  onChanged: (v) => setDialogState(() => bidangId = v),
                ),
              ],
            ),
          ),
          actions: [
            const BatalButton(),
            FilledButton(
              onPressed: () async {
                final nama = namaController.text.trim();
                if (nama.isEmpty) return;
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(dialogContext, true);
                try {
                  final controller = ref.read(timsControllerProvider.notifier);
                  if (tim == null) {
                    await controller.addTim({
                      'namaTim': nama,
                      'deskripsi': deskripsiController.text.trim().isEmpty
                          ? null
                          : deskripsiController.text.trim(),
                      'bidangId': bidangId,
                    });
                  } else {
                    await controller.editTim(tim.id, {
                      'namaTim': nama,
                      'deskripsi': deskripsiController.text.trim().isEmpty
                          ? null
                          : deskripsiController.text.trim(),
                      'bidangId': bidangId,
                    });
                  }
                } on ApiException catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text(e.message)));
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AdminTim tim,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Tim'),
        content: Text('Hapus tim "${tim.namaTim}"?'),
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
        await ref.read(timsControllerProvider.notifier).removeTim(tim.id);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
  }
}
