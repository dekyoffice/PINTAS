import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/dialog_buttons.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(categoriesControllerProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(categoriesControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(context, ref),
        child: const Icon(Icons.add),
      ),
      body: state.when(
        loading: () => const AppLogoLoader(
          label: 'Memuat data kategori...',
          logoWidthFactor: 0.14,
          logoMinWidth: 44,
          logoMaxWidth: 80,
        ),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (categories) => categories.isEmpty
            ? const Center(child: Text('Belum ada kategori.'))
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final category = categories[index];
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.category_outlined,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        category.namaKategori,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${category.bidangNama ?? 'Tanpa bidang'}'
                        '${category.defaultTimNama != null ? ' • ${category.defaultTimNama}' : ''}'
                        '${category.statusAktif ? '' : ' • Nonaktif'}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: category.statusAktif,
                            onChanged: (value) => _toggleActive(
                              context,
                              ref,
                              category,
                              value,
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                _showForm(context, ref, category: category);
                              } else if (value == 'delete') {
                                _confirmDelete(context, ref, category);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: 'edit', child: Text('Ubah')),
                              PopupMenuItem(value: 'delete', child: Text('Hapus')),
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

  Future<void> _toggleActive(
    BuildContext context,
    WidgetRef ref,
    AdminCategory category,
    bool statusAktif,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(adminRepositoryProvider).updateCategory(
            category.id,
            namaKategori: category.namaKategori,
            bidangId: category.bidangId,
            defaultTimId: category.defaultTimId,
            statusAktif: statusAktif,
          );
      await ref.read(categoriesControllerProvider.notifier).refresh();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            statusAktif
                ? 'Kategori "${category.namaKategori}" diaktifkan.'
                : 'Kategori "${category.namaKategori}" dinonaktifkan.',
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _showForm(
    BuildContext context,
    WidgetRef ref, {
    AdminCategory? category,
  }) async {
    final references = await ref.read(referenceListsProvider.future);
    if (!context.mounted) return;
    final namaController = TextEditingController(
      text: category?.namaKategori ?? '',
    );
    int? bidangId = category?.bidangId;
    int? defaultTimId = category?.defaultTimId;

    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final currentTims = bidangId == null
              ? references.tims
              : references.tims.where((t) => t.bidangId == bidangId).toList();

          return AlertDialog(
            title: Text(category == null ? 'Tambah Kategori' : 'Ubah Kategori'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: namaController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Kategori',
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
                    onChanged: (v) => setDialogState(() {
                      bidangId = v;
                      if (defaultTimId != null &&
                          !currentTims.any((t) => t.id == defaultTimId)) {
                        defaultTimId = null;
                      }
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    key: ValueKey('tim_$bidangId'),
                    initialValue: defaultTimId,
                    decoration: const InputDecoration(
                      labelText: 'Default Tim',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Tidak ada'),
                      ),
                      ...currentTims.map(
                        (t) => DropdownMenuItem(
                          value: t.id,
                          child: Text(t.namaTim),
                        ),
                      ),
                    ],
                    onChanged: (v) => setDialogState(() => defaultTimId = v),
                  ),
                ],
              ),
            ),
            actions: [
              BatalButton(onPressed: () => Navigator.pop(dialogContext)),
              FilledButton(
                onPressed: () async {
                  final nama = namaController.text.trim();
                  if (nama.isEmpty) return;
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(dialogContext);
                  try {
                    final notifier = ref.read(
                      categoriesControllerProvider.notifier,
                    );
                    if (category == null) {
                      await notifier.addCategory({
                        'namaKategori': nama,
                        'bidangId': bidangId,
                        'defaultTimId': defaultTimId,
                      });
                    } else {
                      await notifier.editCategory(category.id, {
                        'namaKategori': nama,
                        'bidangId': bidangId,
                        'defaultTimId': defaultTimId,
                      });
                    }
                  } on ApiException catch (e) {
                    messenger.showSnackBar(SnackBar(content: Text(e.message)));
                  }
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AdminCategory category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text('Hapus kategori "${category.namaKategori}"?'),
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
            .read(categoriesControllerProvider.notifier)
            .removeCategory(category.id);
      } on ApiException catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message)));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
        }
      }
    }
  }
}
