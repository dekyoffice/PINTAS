import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/theme/app_theme.dart';
import '../../ticket/models/ticket_models.dart';

class ArchivePdfGenerator {
  static Future<Uint8List> generate({
    required List<Ticket> tickets,
    required String periodeLabel,
    String? lokasiFilter,
  }) async {
    final pdf = pw.Document();
    final dateFmt = DateFormat('dd MMM yyyy', 'id_ID');
    final now = DateTime.now();
    final nowStr = DateFormat('dd MMMM yyyy HH:mm', 'id_ID').format(now);

    // Load lambang for header
    Uint8List? lambangBytes;
    try {
      final data = await rootBundle.load('assets/images/lambang_kalbar.png');
      lambangBytes = data.buffer.asUint8List();
    } catch (_) {}

    final headerColor = PdfColor.fromHex('#00A651');
    final headerLight = PdfColor.fromHex('#F1F5F9');
    final borderColor = PdfColor.fromHex('#E2E8F0');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(18, 16, 18, 16),
        header: (context) {
          return pw.Column(
            children: [
              pw.Row(
                children: [
                  if (lambangBytes != null)
                    pw.Container(
                      width: 36,
                      height: 36,
                      padding: const pw.EdgeInsets.all(3),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.white,
                        borderRadius: pw.BorderRadius.circular(8),
                        border: pw.Border.all(color: borderColor, width: 0.6),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(lambangBytes),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'PEMERINTAH PROVINSI KALIMANTAN BARAT',
                          style: pw.TextStyle(
                            fontSize: 7.5,
                            color: PdfColors.grey700,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 0.4,
                          ),
                        ),
                        pw.Text(
                          'Dinas Komunikasi dan Informatika',
                          style: pw.TextStyle(
                            fontSize: 9,
                            color: PdfColor.fromHex('#0F172A'),
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'PINTAS - Arsip Aduan',
                          style: pw.TextStyle(
                            fontSize: 7.5,
                            color: PdfColors.grey600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: pw.BoxDecoration(
                      color: headerColor,
                      borderRadius: pw.BorderRadius.circular(20),
                    ),
                    child: pw.Text(
                      'ARSIP',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(color: borderColor, thickness: 0.7),
              pw.SizedBox(height: 6),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Periode: $periodeLabel',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey800,
                        ),
                      ),
                      if (lokasiFilter != null && lokasiFilter.isNotEmpty)
                        pw.Text(
                          'Lokasi: $lokasiFilter',
                          style: pw.TextStyle(
                            fontSize: 8,
                            color: PdfColors.grey600,
                          ),
                        ),
                      pw.Text(
                        'Jumlah: ${tickets.length} aduan',
                        style: pw.TextStyle(
                          fontSize: 8,
                          color: PdfColors.grey600,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Dicetak: $nowStr',
                        style: pw.TextStyle(
                          fontSize: 7.5,
                          color: PdfColors.grey600,
                        ),
                      ),
                      pw.Text(
                        'Sumber: PINTAS v1.0.0',
                        style: pw.TextStyle(
                          fontSize: 7,
                          color: PdfColors.grey500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
            ],
          );
        },
        footer: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '© PINTAS - Dokumen Arsip',
                style: pw.TextStyle(fontSize: 7, color: PdfColors.grey500),
              ),
              pw.Text(
                'Hal ${context.pageNumber} / ${context.pagesCount}',
                style: pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
              ),
            ],
          ),
        ),
        build: (context) {
          if (tickets.isEmpty) {
            return [
              pw.SizedBox(height: 40),
              pw.Center(
                child: pw.Text(
                  'Tidak ada data arsip pada periode ini.',
                  style: pw.TextStyle(fontSize: 11, color: PdfColors.grey600),
                ),
              ),
            ];
          }

          // Table header
          final headers = [
            'No',
            'Nomor Aduan',
            'Nama Pemohon',
            'OPD',
            'Lokasi',
            'Kategori',
            'Tgl Selesai',
          ];
          final widths = {
            0: 22.0,
            1: 78.0,
            2: 88.0,
            3: 82.0,
            4: 62.0,
            5: 72.0,
            6: 62.0,
          };

          return [
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: borderColor, width: 0.5),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 7.5,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: pw.BoxDecoration(color: headerColor),
              cellStyle: pw.TextStyle(
                fontSize: 7,
                color: PdfColor.fromHex('#334155'),
              ),
              cellAlignments: {
                0: pw.Alignment.center,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerLeft,
                3: pw.Alignment.centerLeft,
                4: pw.Alignment.centerLeft,
                5: pw.Alignment.centerLeft,
                6: pw.Alignment.center,
              },
              headerAlignments: {
                0: pw.Alignment.center,
                6: pw.Alignment.center,
              },
              columnWidths: widths.map(
                (k, v) => MapEntry(k, pw.FixedColumnWidth(v)),
              ),
              headerHeight: 18,
              cellHeight: 14,
              cellDecoration: (index, data, rowNum) => pw.BoxDecoration(
                color: rowNum.isEven ? PdfColors.white : headerLight,
              ),
              headers: headers,
              data: List.generate(tickets.length, (i) {
                final t = tickets[i];
                final tgl = t.closedAt != null
                    ? dateFmt.format(t.closedAt!.toLocal())
                    : (t.updatedAt != null
                          ? dateFmt.format(t.updatedAt!.toLocal())
                          : '-');
                return [
                  '${i + 1}',
                  t.nomorTiket,
                  t.namaPemohon,
                  t.opd,
                  t.kabupatenKota,
                  t.kategori?.namaKategori ?? '-',
                  tgl,
                ];
              }),
            ),
            pw.SizedBox(height: 14),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      'Pontianak, ${DateFormat('dd MMMM yyyy', 'id_ID').format(now)}',
                      style: pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 36),
                    pw.Text(
                      '( Kepala Diskominfo )',
                      style: pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }
}
