import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Tombol "Batal" yang jelas untuk seluruh dialog konfirmasi aplikasi.
///
/// Berbeda dengan [TextButton] polos yang samar, tombol ini memakai outline
/// tegas + teks tebal + area sentuh lega agar mudah terlihat dan disentuh.
class BatalButton extends StatelessWidget {
  const BatalButton({super.key, this.onPressed});

  /// Default: menutup dialog dengan hasil `false`
  /// (sama seperti `Navigator.pop(context, false)`).
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed ?? () => Navigator.pop(context, false),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        shape: const StadiumBorder(),
      ),
      child: const Text('Batal'),
    );
  }
}
