import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../../shared/widgets/member_tile.dart';
import '../providers/admin_providers.dart';

class TimDetailScreen extends ConsumerWidget {
  const TimDetailScreen({
    super.key,
    required this.timId,
    required this.timName,
  });

  final int timId;
  final String timName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(timDetailProvider(timId));

    return Scaffold(
      appBar: AppBar(title: Text(timName)),
      body: state.when(
        loading: () => const AppLogoLoader(
          label: 'Memuat detail tim...',
          logoWidthFactor: 0.14,
          logoMinWidth: 44,
          logoMaxWidth: 80,
        ),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (detail) {
          final anggota = detail.anggota;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: AppColors.primary.withValues(alpha: 0.06),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.groups_outlined,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              detail.namaTim,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _infoRow(
                        Icons.account_balance_outlined,
                        'Bidang',
                        detail.bidangNama ?? 'Tanpa bidang',
                      ),
                      const SizedBox(height: 8),
                      _infoRow(
                        Icons.people_outline,
                        'Jumlah Anggota',
                        '${detail.jumlahAnggota} orang',
                      ),
                      if (detail.deskripsi != null &&
                          detail.deskripsi!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _infoRow(
                          Icons.notes_outlined,
                          'Deskripsi',
                          detail.deskripsi!,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Anggota Tim',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 10),
              if (anggota.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.person_off_outlined,
                          size: 48,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Belum ada anggota pada tim ini',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...anggota.map(
                  (member) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MemberTile(user: member),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        Expanded(child: Text(value)),
      ],
    );
  }
}
