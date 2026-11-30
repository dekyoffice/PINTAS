import 'package:flutter/material.dart';

/// Loading berbasis logo aplikasi dengan efek reveal horizontal (kiri ke kanan).
///
/// Logo tampil bertahap dari sisi kiri menuju kanan seperti sedang digambar.
/// Setelah seluruh logo muncul, diberikan efek kecil (scale halus) lalu
/// animasi diulang dari kiri selama proses loading masih berlangsung.
class AppLogoLoader extends StatefulWidget {
  const AppLogoLoader({
    super.key,
    this.title,
    this.label = 'Memuat aplikasi...',
    this.labelColor,
    this.revealDuration = const Duration(milliseconds: 1600),
    this.pauseDuration = const Duration(milliseconds: 400),
    this.logoWidthFactor = 0.36,
    this.logoMinWidth = 120.0,
    this.logoMaxWidth = 180.0,
    this.assetPath = 'assets/icon/loading_logo.png',
  });

  /// Judul yang tampil di bawah logo (di atas [label]), opsional.
  final String? title;

  /// Teks yang tampil di bawah logo.
  final String label;

  /// Warna teks label (default mengikuti tema aplikasi).
  final Color? labelColor;

  /// Durasi satu kali reveal dari kiri sampai logo penuh.
  final Duration revealDuration;

  /// Jeda singkat setelah logo penuh sebelum diulang dari kiri.
  final Duration pauseDuration;

  /// Ukuran lebar logo relatif terhadap lebar layar.
  final double logoWidthFactor;

  /// Batas bawah lebar logo (dalam logical pixel) agar logo tidak terlalu kecil.
  final double logoMinWidth;

  /// Batas atas lebar logo (dalam logical pixel) agar logo tidak terlalu besar.
  final double logoMaxWidth;

  /// Lokasi aset gambar logo.
  final String assetPath;

  @override
  State<AppLogoLoader> createState() => _AppLogoLoaderState();
}

class _AppLogoLoaderState extends State<AppLogoLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _reveal;
  late final Animation<double> _pulse;
  late final Animation<double> _fade;

  static const double _logoAspect =
      1.0; // aset logo loading pintas 1254x1254 (1:1)

  @override
  void initState() {
    super.initState();
    final total =
        widget.revealDuration.inMilliseconds +
        widget.pauseDuration.inMilliseconds;
    final revealT =
        widget.revealDuration.inMilliseconds / total.clamp(1, 1 << 31);

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    )..repeat();

    _reveal = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0, revealT, curve: Curves.easeInOut),
      ),
    );

    _fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0, revealT * 0.25, curve: Curves.easeInOut),
      ),
    );

    _pulse =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.03), weight: 50),
          TweenSequenceItem(tween: Tween(begin: 1.03, end: 1.0), weight: 50),
        ]).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(revealT, 1.0, curve: Curves.easeInOut),
          ),
        );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final logoW = (screenW * widget.logoWidthFactor)
        .clamp(widget.logoMinWidth, widget.logoMaxWidth)
        .toDouble();
    final logoH = logoW * _logoAspect;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: logoW,
            height: logoH,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                // Ruang cadang tetap agar label di bawah tidak melompat.
                Opacity(
                  opacity: 0,
                  child: Image.asset(
                    widget.assetPath,
                    width: logoW,
                    height: logoH,
                    fit: BoxFit.contain,
                  ),
                ),
                ClipRect(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: _reveal.value.clamp(0.0, 1.0),
                        child: Opacity(
                          opacity: _fade.value,
                          child: Transform.scale(
                            scale: _pulse.value,
                            child: Image.asset(
                              widget.assetPath,
                              width: logoW,
                              height: logoH,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          if (widget.title != null) ...[
            const SizedBox(height: 14),
            Text(
              widget.title!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: widget.labelColor,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 4),
          ],
          SizedBox(height: widget.title == null ? 16 : 8),
          Text(
            widget.label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: widget.labelColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
