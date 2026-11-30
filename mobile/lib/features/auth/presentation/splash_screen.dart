import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_logo_loader.dart';
import '../providers/auth_providers.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: const Center(
        child: AppLogoLoader(
          title: 'PINTAS',
          label: 'Memuat aplikasi...',
          labelColor: Colors.white,
          logoWidthFactor: 0.18,
          logoMinWidth: 56,
          logoMaxWidth: 84,
        ),
      ),
    );
  }
}
