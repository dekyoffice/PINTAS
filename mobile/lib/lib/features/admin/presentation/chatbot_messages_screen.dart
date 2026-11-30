import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/dialog_buttons.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class ChatbotMessagesScreen extends ConsumerWidget {
  const ChatbotMessagesScreen({super.key});

  // Penanda yang otomatis dari sistem — admin tinggal pilih untuk disisipkan
  static const _allPlaceholders = [
    '{nama}',
    '{daftar_layanan}',
    '{kategori}',
    '{tim}',
    '{jam_mulai}',
    '{jam_selesai}',
  ];

  static const _placeholders = {
    'sambutan': '{nama}',
    'permintaan_data': '',
    'menu_layanan': '{daftar_layanan}',
    'konfirmasi_kategori': '{kategori}, {tim}',
    'di_luar_jam': '{jam_mulai}, {jam_selesai}',
  };

  static const _icons = {
    'sambutan': Icons.waving_hand_outlined,
    'permintaan_data': Icons.badge_outlined,
    'menu_layanan': Icons.format_list_numbered_outlined,
    'konfirmasi_kategori': Icons.check_circle_outline,
    'di_luar_jam': Icons.nights_stay_outlined,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(chatbotMessagesControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pesan Otomatis')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddForm(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Pesan'),
      ),
      body: state.when(
        loading: () => const AppLogoLoader(
          label: 'Memuat pesan otomatis...',
          logoWidthFactor: 0.14,
          logoMinWidth: 44,
          logoMaxWidth: 80,
        ),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (messages) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.statusDiproses.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.statusDiproses.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: AppColors.statusDiproses,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pesan ini dikirim otomatis oleh chatbot WhatsApp ke pelanggan. '
                        'Ketuk pesan untuk mengubah isinya, atau matikan sakelar agar tidak dikirim. '
                        'Gunakan penanda seperti {nama} untuk mengisi data otomatis.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const _OfficeHoursCard(),
            Expanded(
              child: messages.isEmpty
                  ? const Center(child: Text('Belum ada pesan otomatis.'))
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(chatbotMessagesControllerProvider.notifier)
                          .refresh(),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: messages.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          return _messageCard(context, ref, message);
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _messageCard(
    BuildContext context,
    WidgetRef ref,
    AdminChatbotMessage message,
  ) {
    final color = message.isActive ? AppColors.primary : Colors.grey;
    final String? placeholder = _placeholders[message.key];

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showForm(context, ref, message),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _icons[message.key] ?? Icons.chat_bubble_outline,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            message.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (message.isActive
                                        ? AppColors.statusSelesai
                                        : Colors.grey)
                                    .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            message.isActive ? 'Aktif' : 'Nonaktif',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: message.isActive
                                  ? AppColors.statusSelesai
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (placeholder != null && placeholder.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Penanda: $placeholder',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.statusDiproses,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      message.body.replaceAll('\n', ' '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Switch(
                    value: message.isActive,
                    activeThumbColor: AppColors.primary,
                    onChanged: (_) async {
                      try {
                        await ref
                            .read(chatbotMessagesControllerProvider.notifier)
                            .toggleActive(message);
                      } on ApiException catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(e.message)));
                        }
                      }
                    },
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_vert_rounded,
                      size: 18,
                      color: AppColors.textTertiary,
                    ),
                    onSelected: (value) async {
                      if (value == 'edit') {
                        _showForm(context, ref, message);
                      } else if (value == 'delete') {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Hapus Pesan'),
                            content: Text('Hapus "${message.label}"?'),
                            actions: [
                              const BatalButton(),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) {
                          try {
                            await ref
                                .read(
                                  chatbotMessagesControllerProvider.notifier,
                                )
                                .deleteMessage(message.id);
                            if (context.mounted)
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Pesan dihapus.')),
                              );
                          } on ApiException catch (e) {
                            if (context.mounted)
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.message)),
                              );
                          }
                        }
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 18),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: Color(0xFFDC2626),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Hapus',
                              style: TextStyle(color: Color(0xFFDC2626)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddForm(BuildContext context, WidgetRef ref) async {
    final keyController = TextEditingController();
    final labelController = TextEditingController();
    final bodyController = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tambah Pesan Otomatis'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: keyController,
                decoration: const InputDecoration(
                  labelText: 'Key (unik, huruf kecil & underscore)',
                  hintText: 'contoh: sapaan_custom',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: labelController,
                decoration: const InputDecoration(
                  labelText: 'Label',
                  hintText: 'Judul pesan',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Penanda otomatis:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final ph in _allPlaceholders)
                    ActionChip(
                      label: Text(ph, style: const TextStyle(fontSize: 11)),
                      onPressed: () {
                        final text = bodyController.text;
                        final sel = bodyController.selection;
                        final pos = sel.isValid ? sel.baseOffset : text.length;
                        final newText =
                            text.substring(0, pos.clamp(0, text.length)) +
                            ph +
                            text.substring(pos.clamp(0, text.length));
                        bodyController.text = newText;
                        bodyController.selection = TextSelection.collapsed(
                          offset: pos + ph.length,
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bodyController,
                maxLines: 7,
                decoration: const InputDecoration(
                  labelText: 'Isi Pesan',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          BatalButton(onPressed: () => Navigator.pop(dialogContext)),
          FilledButton(
            onPressed: () async {
              final key = keyController.text.trim();
              final label = labelController.text.trim();
              final body = bodyController.text.trim();
              if (key.isEmpty || label.isEmpty || body.isEmpty) return;
              Navigator.pop(dialogContext);
              try {
                await ref
                    .read(chatbotMessagesControllerProvider.notifier)
                    .addMessage(key: key, label: label, body: body);
                messenger.showSnackBar(
                  const SnackBar(content: Text('Pesan berhasil ditambahkan.')),
                );
              } on ApiException catch (e) {
                messenger.showSnackBar(SnackBar(content: Text(e.message)));
              }
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  Future<void> _showForm(
    BuildContext context,
    WidgetRef ref,
    AdminChatbotMessage message,
  ) async {
    final labelController = TextEditingController(text: message.label);
    final bodyController = TextEditingController(text: message.body);
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Edit: ${message.label}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: labelController,
                decoration: const InputDecoration(
                  labelText: 'Label',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Penanda otomatis (tap untuk sisipkan):',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final ph in _allPlaceholders)
                    ActionChip(
                      label: Text(ph, style: const TextStyle(fontSize: 11)),
                      onPressed: () {
                        final text = bodyController.text;
                        final sel = bodyController.selection;
                        final pos = sel.isValid ? sel.baseOffset : text.length;
                        final newText =
                            text.substring(0, pos.clamp(0, text.length)) +
                            ph +
                            text.substring(pos.clamp(0, text.length));
                        bodyController.text = newText;
                        bodyController.selection = TextSelection.collapsed(
                          offset: pos + ph.length,
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bodyController,
                maxLines: 9,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  labelText: 'Isi Pesan',
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                  helperText: 'Key: ${message.key} (tidak dapat diubah)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          BatalButton(onPressed: () => Navigator.pop(dialogContext)),
          FilledButton(
            onPressed: () async {
              final label = labelController.text.trim();
              final body = bodyController.text.trim();
              if (body.isEmpty || label.isEmpty) return;
              Navigator.pop(dialogContext);
              try {
                await ref
                    .read(chatbotMessagesControllerProvider.notifier)
                    .editMessage(message.id, body, label: label);
                messenger.showSnackBar(
                  const SnackBar(content: Text('Pesan berhasil disimpan.')),
                );
              } on ApiException catch (e) {
                messenger.showSnackBar(SnackBar(content: Text(e.message)));
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

class _OfficeHoursCard extends ConsumerWidget {
  const _OfficeHoursCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(chatbotSettingsControllerProvider);

    return settings.when(
      loading: () => const SizedBox.shrink(),
      error: (error, _) => const SizedBox.shrink(),
      data: (data) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ListTile(
            leading: Icon(Icons.schedule, color: AppColors.statusMenunggu),
            title: const Text(
              'Jam Operasional',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            subtitle: Text(
              'Di luar jam ini pelanggan menerima pesan otomatis (${data.displayRange})',
              style: TextStyle(fontSize: 12.5),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showOfficeHoursForm(context, ref, data),
          ),
        ),
      ),
    );
  }

  Future<void> _showOfficeHoursForm(
    BuildContext context,
    WidgetRef ref,
    AdminChatbotSettings settings,
  ) async {
    TimeOfDay start = _parse(settings.officeStart);
    TimeOfDay end = _parse(settings.officeEnd);
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Jam Operasional'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _timeField(
                context,
                label: 'Jam Mulai',
                time: start,
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: start,
                  );
                  if (picked != null) setDialogState(() => start = picked);
                },
              ),
              const SizedBox(height: 12),
              _timeField(
                context,
                label: 'Jam Selesai',
                time: end,
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: end,
                  );
                  if (picked != null) setDialogState(() => end = picked);
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Zona waktu WIB (Asia/Jakarta)',
                style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
              ),
            ],
          ),
          actions: [
            BatalButton(onPressed: () => Navigator.pop(dialogContext)),
            FilledButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                try {
                  await ref
                      .read(chatbotSettingsControllerProvider.notifier)
                      .save(
                        officeStart: _format(start),
                        officeEnd: _format(end),
                      );
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Jam operasional berhasil disimpan.'),
                    ),
                  );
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

  Widget _timeField(
    BuildContext context, {
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.access_time),
        ),
        child: Text(time.format(context)),
      ),
    );
  }

  TimeOfDay _parse(String value) {
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 7,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
  }

  String _format(TimeOfDay time) {
    final hours = time.hour.toString().padLeft(2, '0');
    final minutes = time.minute.toString().padLeft(2, '0');
    return '$hours:$minutes';
  }
}
