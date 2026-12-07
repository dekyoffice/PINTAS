import 'package:cached_network_image/cached_network_image.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_config.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/ticket_models.dart';

/// Warna yang dipakai halaman chat web (tema WhatsApp).
class ChatPalette {
  ChatPalette._();

  static const header = Color(0xFFF0F2F5);
  static const background = Color(0xFFEFEAE2);
  static const dot = Color(0xFFD3CBBF);
  static const bubbleIncoming = Colors.white;
  static const bubbleOutgoing = Color(0xFFD9FDD3);
  static const green = Color(0xFF25D366);
  static const greenDark = Color(0xFF128C7E);
  static const blueTick = Color(0xFF34B7F1);
}

Future<void> openWhatsAppChat(String nomor) async {
  final digits = nomor.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return;
  final uri = Uri.parse('https://wa.me/$digits');
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw Exception('Tidak dapat membuka WhatsApp');
  }
}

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
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Text(
                  'Pemohon',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FaIcon(
                FontAwesomeIcons.whatsapp,
                size: 11,
                color: ChatPalette.green,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  nomor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF047857),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Flexible(
                child: Text(
                  '• WhatsApp Gateway Helpdesk',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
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

  String get _initials {
    final parts = nama.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: const Color(0xFFCBD5E1),
            child: Text(
              _initials,
              style: const TextStyle(
                color: Color(0xFF334155),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const Positioned(
            right: -2,
            bottom: -2,
            child: CircleAvatar(
              radius: 6,
              backgroundColor: ChatPalette.green,
            ),
          ),
        ],
      ),
    );
  }
}

class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.message,
    this.namaPemohon = 'Pemohon',
  });

  final Message message;
  final String namaPemohon;

  @override
  Widget build(BuildContext context) {
    final outgoing = message.isOutgoing;
    final maxWidth = MediaQuery.of(context).size.width * 0.78;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment:
            outgoing ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!outgoing) _SmallAvatar(nama: namaPemohon),
          if (!outgoing) const SizedBox(width: 8),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: outgoing
                    ? ChatPalette.bubbleOutgoing
                    : ChatPalette.bubbleIncoming,
                border: Border.all(
                  color: outgoing
                      ? const Color(0xFFB7E4C0)
                      : const Color(0xFFE2E8F0),
                ),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(outgoing ? 16 : 4),
                  bottomRight: Radius.circular(outgoing ? 4 : 16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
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
                          size: 12,
                          color: Color(0xFF047857),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Pesan Otomatis Chatbot',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF047857),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    outgoing
                        ? 'Anda (Petugas Helpdesk)'
                        : (namaPemohon.isEmpty ? 'Pemohon' : namaPemohon),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: outgoing
                          ? const Color(0xFF065F46)
                          : const Color(0xFF1E3A8A),
                    ),
                  ),
                  if (message.lampiran != null &&
                      message.lampiran!.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    AttachmentPreview(
                      url: message.lampiran!,
                      name: attachmentName(message.lampiran!),
                    ),
                    if (_hasVisibleText) const SizedBox(height: 6),
                  ],
                  if (_hasVisibleText)
                    Text(
                      message.isiPesan,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormatter.chatTime(message.createdAt),
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: Color(0xFF94A3B8),
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        outgoing ? Icons.done_all : Icons.done,
                        size: 13,
                        color: outgoing
                            ? (message.isRead
                                ? ChatPalette.blueTick
                                : const Color(0xFF64748B))
                            : const Color(0xFF94A3B8),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Placeholder media dari webhook tidak ditampilkan sebagai teks.
  bool get _hasVisibleText {
    final text = message.isiPesan.trim();
    if (text.isEmpty) return false;
    return !RegExp(r'^\[Lampiran diterima:.*\]$').hasMatch(text);
  }
}

String attachmentName(String url) {
  final segments = url.split('/');
  return segments.isNotEmpty ? segments.last : 'Lampiran';
}

class _SmallAvatar extends StatelessWidget {
  const _SmallAvatar({required this.nama});

  final String nama;

  String get _initials {
    final parts = nama.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 14,
      backgroundColor: const Color(0xFFCBD5E1),
      child: Text(
        _initials,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: Color(0xFF334155),
        ),
      ),
    );
  }
}

class ChatDateSeparator extends StatelessWidget {
  const ChatDateSeparator({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 2,
            ),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}

class ChatEncryptionNotice extends StatelessWidget {
  const ChatEncryptionNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          border: Border.all(color: const Color(0xFFFDE68A)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'Pesan terenkripsi aman secara end-to-end melalui WhatsApp Gateway Helpdesk.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, color: Color(0xFF92400E)),
        ),
      ),
    );
  }
}

/// Pemberitahuan di bawah chat untuk kondisi tidak dapat membalas
/// (menunggu, sedang ditangani petugas lain, atau sudah selesai).
class ChatFooterNotice extends StatelessWidget {
  const ChatFooterNotice({
    super.key,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: ChatPalette.header,
          border: const Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_outline, size: 17, color: Color(0xFF64748B)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF475569),
                  height: 1.35,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.person_add_outlined, size: 16),
                label: Text(actionLabel!),
                style: FilledButton.styleFrom(
                  backgroundColor: ChatPalette.greenDark,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Timeline chat yang mengikuti tampilan halaman chat web:
/// latar bertitik, tanggal, keluhan awal, lalu bubble WA masuk/keluar.
class ChatTimeline extends StatelessWidget {
  const ChatTimeline({
    super.key,
    required this.ticket,
    required this.messages,
    this.controller,
  });

  final Ticket ticket;
  final List<Message> messages;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: ChatPalette.background),
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _ChatDotsPainter())),
          ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            children: [
              ChatDateSeparator(
                label: DateFormatter.chatFullDay(ticket.createdAt),
              ),
              const ChatEncryptionNotice(),
              if (ticket.keluhan != null && ticket.keluhan!.trim().isNotEmpty)
                _InitialComplaint(
                  namaPemohon: ticket.namaPemohon,
                  keluhan: ticket.keluhan!.trim(),
                  waktu: DateFormatter.chatTime(ticket.createdAt),
                ),
              if (messages.isEmpty)
                const _EmptyChatNotice()
              else
                ...messages.map(
                  (m) => ChatBubble(
                    message: m,
                    namaPemohon: ticket.namaPemohon,
                  ),
                ),
              const SizedBox(height: 6),
            ],
          ),
        ],
      ),
    );
  }
}

class _InitialComplaint extends StatelessWidget {
  const _InitialComplaint({
    required this.namaPemohon,
    required this.keluhan,
    required this.waktu,
  });

  final String namaPemohon;
  final String keluhan;
  final String waktu;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _SmallAvatar(nama: namaPemohon),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: ChatPalette.bubbleIncoming,
                border: Border.all(color: const Color(0xFFE2E8F0)),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(4),
                  bottomRight: Radius.circular(16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$namaPemohon (Keluhan Masuk)',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    keluhan,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        waktu,
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: Color(0xFF94A3B8),
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.done,
                        size: 13,
                        color: Color(0xFF94A3B8),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyChatNotice extends StatelessWidget {
  const _EmptyChatNotice();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Text(
          'Belum ada balasan percakapan. Balasan pertama akan muncul di sini.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
        ),
      ),
    );
  }
}

class _ChatDotsPainter extends CustomPainter {
  const _ChatDotsPainter();

  static const double spacing = 16;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ChatPalette.dot
      ..style = PaintingStyle.fill;
    for (var x = spacing / 2; x < size.width; x += spacing) {
      for (var y = spacing / 2; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 0.75, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
