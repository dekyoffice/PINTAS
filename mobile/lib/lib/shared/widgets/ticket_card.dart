import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/route_paths.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../features/ticket/models/ticket_models.dart';
import 'status_badge.dart';

/// Kartu aduan gaya panel detail: nomor tiket + status di pojok kanan atas,
/// keterangan (tanggal & jam, kategori, tim, prioritas) tersusun rapi di bawahnya.
/// Aduan yang baru masuk (status menunggu) tetap berlatar oranye.
class TicketCard extends StatelessWidget {
  const TicketCard({super.key, required this.ticket, this.onTap});

  final Ticket ticket;
  final VoidCallback? onTap;

  static const _orangeSoft = Color(0xFFFFF7ED);
  static const _orangeBorder = Color(0xFFFDBA74);
  static const _line = Color(0xFFEEF2F7);
  static const _muted = Color(0xFF64748B);
  static const _faint = Color(0xFF94A3B8);

  @override
  Widget build(BuildContext context) {
    final isNew = ticket.status == 'menunggu';
    final kategori = ticket.kategori?.namaKategori;
    final tim = ticket.currentTim?.namaTim;
    final prioritas = ticket.priority is Map
        ? (ticket.priority['nama_prioritas']?.toString())
        : null;
    final prioritasWarna = ticket.priority is Map
        ? (ticket.priority['warna']?.toString())
        : null;
    final preview = (ticket.lastMessage ?? '').trim();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap ?? () => context.push(RoutePaths.ticketDetail(ticket.id)),
        child: Ink(
          decoration: BoxDecoration(
            color: isNew ? _orangeSoft : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isNew ? _orangeBorder : _line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Kanal + nomor tiket, status di pojok kanan atas
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              height: 6,
                              width: 6,
                              decoration: const BoxDecoration(
                                color: Color(0xFF22C55E),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'WHATSAPP${kategori != null ? ' · ${kategori.toUpperCase()}' : ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: _faint,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '#${ticket.nomorTiket}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (ticket.unreadCount > 0) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF97316),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            ticket.unreadCount > 9
                                ? '9+'
                                : '${ticket.unreadCount}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      StatusBadge(status: ticket.status),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 8),
              Text(
                ticket.namaPemohon,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${ticket.opd} · ${ticket.kabupatenKota}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: _muted,
                ),
              ),

              // Keterangan: tanggal & jam, kategori, tim, prioritas
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _Meta(
                    icon: Icons.schedule_rounded,
                    text: DateFormatter.full(ticket.createdAt),
                  ),
                  _Meta(
                    icon: Icons.sell_outlined,
                    text: kategori ?? 'Belum dikategorikan',
                  ),
                  if (tim != null) _Meta(icon: Icons.groups_2_outlined, text: tim),
                  if (prioritas != null)
                    _Meta(
                      icon: Icons.flag_outlined,
                      text: prioritas,
                      color: _parseColor(prioritasWarna) ?? AppColors.statusMenunggu,
                    ),
                ],
              ),

              if (preview.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 12,
                        color: _faint,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: _muted),
                      ),
                    ),
                  ],
                ),
              ],

              if (ticket.labels.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final l in ticket.labels)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (_parseColor(l.warna) ?? _muted)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: (_parseColor(l.warna) ?? _muted)
                                .withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          l.namaLabel ?? '',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _parseColor(l.warna) ?? _muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static Color? _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length != 6) return null;
    final value = int.tryParse(clean, radix: 16);
    return value == null ? null : Color(0xFF000000 | value);
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? const Color(0xFF64748B);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color ?? const Color(0xFF94A3B8)),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 190),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: c,
            ),
          ),
        ),
      ],
    );
  }
}
