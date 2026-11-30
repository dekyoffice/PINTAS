import 'package:flutter/material.dart';

import 'app_logo_loader.dart';

/// Wrapper ringan untuk [AppLogoLoader] agar pemakaian lama tetap berfungsi.
class AppLoading extends StatelessWidget {
  const AppLoading({super.key, this.label = 'Memuat aplikasi...'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return AppLogoLoader(label: label);
  }
}
