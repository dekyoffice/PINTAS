import 'package:flutter/material.dart';

import '../../../shared/widgets/dialog_buttons.dart';
import '../../admin/models/admin_models.dart';

/// Dialog pemilih layanan yang dipakai bersama oleh halaman chat dan
/// halaman Detail Aduan, mengikuti modal "Ubah Layanan" di website.
Future<int?> showLayananPicker({
  required BuildContext context,
  required Future<List<AdminCategory>> categoriesFuture,
  int? selectedId,
}) async {
  List<AdminCategory> categories;
  try {
    categories = await categoriesFuture;
  } catch (_) {
    return null;
  }
  if (!context.mounted) return null;

  int? picked = selectedId;
  return showDialog<int>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.label_outline_rounded, color: Color(0xFF1E3A8A)),
            SizedBox(width: 10),
            Text('Ubah Layanan'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih layanan baru untuk aduan ini.',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: SingleChildScrollView(
                  child: RadioGroup<int>(
                    groupValue: picked,
                    onChanged: (v) => setDialogState(() => picked = v),
                    child: Column(
                      children: [
                        for (final c in categories)
                          RadioListTile<int>(
                            value: c.id,
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              c.namaKategori,
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          const BatalButton(),
          FilledButton(
            onPressed: picked == null ? null : () => Navigator.pop(ctx, picked),
            child: const Text('Simpan Perubahan'),
          ),
        ],
      ),
    ),
  );
}
