import 'package:cached_network_image/cached_network_image.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/ticket_models.dart';

class WhatsAppHeader extends StatelessWidget {
  const WhatsAppHeader({super.key, required this.nama, required this.nomor});

  final String nama;
  final String nomor;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            nama,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 1),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FaIcon(
                FontAwesomeIcons.whatsapp,
                size: 11,
                color: Color(0xFFBFDBFE),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  nomor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFBFDBFE),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class CustomerAvatar extends StatelessWidget {
  const CustomerAvatar({super.key, required this.nama});

  final String nama;

  static const _palette = [
    Color(0xFFE91E63),
    Color(0xFF9C27B0),
    Color(0xFF3F51B5),
    Color(0xFF009688),
    Color(0xFFF57C00),
    Color(0xFF795548),
    Color(0xFF607D8B),
  ];

  Color get _color {
    final seed = nama.codeUnits.fold<int>(0, (a, b) => a + b);
    return _palette[seed % _palette.length];
  }

  String get _initial {
    final cleaned = nama.trim();
    if (cleaned.isEmpty) return '?';
    return cleaned.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 10),
      child: Center(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: _color,
              child: Text(
                _initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Positioned(
              right: -4,
              bottom: -4,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const FaIcon(
                  FontAwesomeIcons.whatsapp,
                  color: AppColors.primary,
                  size: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.message});

  final Message message;

  @override
  Widget build(BuildContext context) {
    final outgoing = message.isOutgoing;

    return Align(
      alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: outgoing ? AppColors.chatOutgoing : AppColors.chatIncoming,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(outgoing ? 14 : 2),
            bottomRight: Radius.circular(outgoing ? 2 : 14),
          ),
        ),
        child: Column(
          crossAxisAlignment: outgoing
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.fromSistem) ...[
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.smart_toy_outlined,
                    size: 13,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Pesan Otomatis Chatbot',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
            ],
            if (message.fromPegawai && message.pegawai?.nama != null)
              Text(
                message.pegawai!.nama!,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (message.lampiran != null && message.lampiran!.isNotEmpty) ...[
              AttachmentPreview(
                url: message.lampiran!,
                name: _attachmentName(message.lampiran!),
              ),
              if (_hasVisibleText) const SizedBox(height: 6),
            ],
            if (_hasVisibleText)
              Text(
                message.isiPesan,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Builder(
                  builder: (context) {
                    final day = DateFormatter.chatDay(message.createdAt);
                    final time = DateFormatter.chatTime(message.createdAt);
                    return RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        children: [
                          if (day.isNotEmpty) TextSpan(text: '$day • '),
                          TextSpan(
                            text: time,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (outgoing) ...[const SizedBox(width: 3), _statusIcon()],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Placeholder media dari webhook tidak ditampilkan sebagai teks.
  bool get _hasVisibleText {
    final text = message.isiPesan.trim();
    if (text.isEmpty) return false;
    return !RegExp(r'^\[Lampiran diterima:.*\]$').hasMatch(text);
  }

  Widget _statusIcon() {
    final color = message.isRead
        ? const Color(0xFF53BDEB)
        : const Color(0xFF8E9AA3);
    return Icon(
      message.isRead || message.isDelivered ? Icons.done_all : Icons.done,
      size: 14,
      color: color,
    );
  }

  String _attachmentName(String url) {
    final segments = url.split('/');
    return segments.isNotEmpty ? segments.last : 'Lampiran';
  }
}

class AttachmentPreview extends StatelessWidget {
  const AttachmentPreview({super.key, required this.url, required this.name});

  final String url;
  final String name;

  bool get _isImage {
    final lower = name.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp');
  }

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConfig.resolveUrl(url);
    if (_isImage) {
      return GestureDetector(
        onTap: () => _openImage(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: CachedNetworkImage(
            imageUrl: resolved,
            width: 180,
            fit: BoxFit.cover,
            placeholder: (context, _) => Container(
              width: 180,
              height: 120,
              color: Colors.black12,
              child: const Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            errorWidget: (context, _, __) => _fileChip(context),
          ),
        ),
      );
    }
    return _fileChip(context);
  }

  Widget _fileChip(BuildContext context) {
    return InkWell(
      onTap: () => _open(context),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.attach_file, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context) {
    final resolved = ApiConfig.resolveUrl(url);
    launchUrl(Uri.parse(resolved), mode: LaunchMode.externalApplication);
  }

  /// Gambar dibuka sebagai pratinjau penuh di dalam aplikasi (bisa zoom),
  /// bukan dilempar ke browser.
  void _openImage(BuildContext context) {
    final resolved = ApiConfig.resolveUrl(url);
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black87,
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (context, _, __) => FullScreenImagePreview(
          url: resolved,
          name: name,
        ),
        transitionsBuilder: (context, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }
}

class FullScreenImagePreview extends StatelessWidget {
  const FullScreenImagePreview({super.key, required this.url, required this.name});

  final String url;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => Navigator.of(context).maybePop(),
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Center(
                    child: CachedNetworkImage(
                      imageUrl: url,
                      fit: BoxFit.contain,
                      placeholder: (context, _) => const Center(
                        child: SizedBox(
                          width: 26,
                          height: 26,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      errorWidget: (context, _, _) => const Center(
                        child: Text(
                          'Gambar gagal dimuat',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close, color: Colors.white),
                tooltip: 'Tutup',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
