import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../../../shared/widgets/member_tile.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class BidangDetailScreen extends ConsumerWidget {
  const BidangDetailScreen({
    super.key,
    required this.bidangId,
    required this.bidangName,
  });

  final int bidangId;
  final String bidangName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bidangDetailProvider(bidangId));

    return Scaffold(
      appBar: AppBar(title: Text(bidangName)),
      body: state.when(
        loading: () => const AppLogoLoader(
          label: 'Memuat detail bidang...',
          logoWidthFactor: 0.14,
          logoMinWidth: 44,
          logoMaxWidth: 80,
        ),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (detail) {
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
                            Icons.account_balance_outlined,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              detail.namaBidang,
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
                        Icons.groups_outlined,
                        'Jumlah Tim',
                        '${detail.jumlahTim} tim',
                      ),
                      const SizedBox(height: 8),
                      _infoRow(
                        Icons.people_outline,
                        'Jumlah Anggota',
                        '${detail.jumlahAnggota} orang',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Tim dalam Bidang Ini',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 10),
              if (detail.tims.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.groups_outlined,
                          size: 48,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Belum ada tim pada bidang ini',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...detail.tims.map(
                  (tim) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _TimSection(tim: tim),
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

class _TimSection extends StatelessWidget {
  const _TimSection({required this.tim});

  final BidangTim tim;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.groups_outlined,
              size: 20,
              color: AppColors.primary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${tim.namaTim} (${tim.jumlahAnggota})',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (tim.anggota.isEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 26),
            child: Text(
              'Belum ada anggota',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          )
        else
          ...tim.anggota.map(
            (member) => Padding(
              padding: const EdgeInsets.only(left: 26, bottom: 8),
              child: MemberTile(user: member),
            ),
          ),
      ],
    );
  }
}
