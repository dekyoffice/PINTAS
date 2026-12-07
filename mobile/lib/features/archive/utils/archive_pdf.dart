import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../ticket/models/ticket_models.dart';

class ArchivePdfGenerator {
  static Future<Uint8List> generate({
    required List<Ticket> tickets,
    required String periodeLabel,
    String? layananLabel,
    String? dicetakOleh,
  }) async {
    final pdf = pw.Document();
    final dateFmt = DateFormat('dd/MM/yyyy', 'id_ID');
    final now = DateTime.now();
    final nowStr = DateFormat('dd MMMM yyyy HH:mm', 'id_ID').format(now);

    Uint8List? lambangBytes;
    try {
      final data = await rootBundle.load('assets/images/lambang_kalbar.png');
      lambangBytes = data.buffer.asUint8List();
    } catch (_) {}

    final headerColor = PdfColor.fromHex('#00A651');
    final headerLight = PdfColor.fromHex('#F1F5F9');
    final borderColor = PdfColor.fromHex('#E2E8F0');
    final darkText = PdfColor.fromHex('#0F172A');

    // Rekap kinerja staf, dihitung dari tiket arsip (semua berstatus selesai).
    final staffStats = <String, _StaffStat>{};
    for (final t in tickets) {
      final nama = (t.currentPegawai?.nama ?? '').trim();
      final bidang = (t.currentTim?.namaTim ?? '').trim();
      final key = '$nama|$bidang';
      final stat = staffStats.putIfAbsent(
        key,
        () => _StaffStat(
          nama: nama.isEmpty ? 'Belum Ditugaskan' : nama,
          bidang: bidang.isEmpty ? 'Front Desk' : bidang,
        ),
      );
      stat.handled++;
      if (t.isClosed) stat.resolved++;
    }
    final staffList = staffStats.values.toList()
      ..sort((a, b) => b.handled.compareTo(a.handled));

    String cut(String? value, int max) {
      final text = (value ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
      if (text.isEmpty) return '-';
      if (text.length <= max) return text;
      return '${text.substring(0, max)}...';
    }

    pw.Widget buildTable(
      List<String> headers,
      List<List<String>> rows, {
      Map<int, pw.TableColumnWidth>? widths,
      Map<int, pw.Alignment>? alignments,
    }) {
      return pw.TableHelper.fromTextArray(
        border: pw.TableBorder.all(color: borderColor, width: 0.5),
        headerStyle: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 7,
          fontWeight: pw.FontWeight.bold,
        ),
        headerDecoration: pw.BoxDecoration(color: headerColor),
        cellStyle: pw.TextStyle(
          fontSize: 6.8,
          color: PdfColor.fromHex('#334155'),
        ),
        cellAlignments: alignments,
        headerAlignments: alignments,
        columnWidths: widths,
        headerHeight: 18,
        cellHeight: 14,
        cellPadding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
        cellDecoration: (index, data, rowNum) => pw.BoxDecoration(
          color: rowNum.isEven ? PdfColors.white : headerLight,
        ),
        headers: headers,
        data: rows,
      );
    }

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
                            color: darkText,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'PINTAS - Laporan Kinerja Helpdesk',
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
                      if (layananLabel != null && layananLabel.isNotEmpty)
                        pw.Text(
                          'Layanan: $layananLabel',
                          style: pw.TextStyle(
                            fontSize: 8,
                            color: PdfColors.grey600,
                          ),
                        ),
                      pw.Text(
                        'Jumlah: ${tickets.length} aduan selesai',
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

          return [
            pw.Text(
              '1. DAFTAR ARSIP ADUAN SELESAI',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: darkText,
              ),
            ),
            pw.SizedBox(height: 6),
            buildTable(
              [
                'No',
                'No Tiket',
                'Tgl Masuk',
                'Pemohon',
                'Layanan',
                'Kendala',
                'Penanggung Jawab',
                'Tgl Selesai',
              ],
              List.generate(tickets.length, (i) {
                final t = tickets[i];
                final tglMasuk = t.createdAt != null
                    ? dateFmt.format(t.createdAt!.toLocal())
                    : '-';
                final tglSelesai = t.closedAt != null
                    ? dateFmt.format(t.closedAt!.toLocal())
                    : (t.updatedAt != null
                          ? dateFmt.format(t.updatedAt!.toLocal())
                          : '-');
                return [
                  '${i + 1}',
                  t.nomorTiket,
                  tglMasuk,
                  cut(t.namaPemohon, 24),
                  cut(t.kategori?.namaKategori, 20),
                  cut(t.keluhan, 60),
                  cut(t.currentPegawai?.nama, 18),
                  tglSelesai,
                ];
              }),
              widths: {
                0: const pw.FixedColumnWidth(20),
                1: const pw.FlexColumnWidth(1.1),
                2: const pw.FlexColumnWidth(0.95),
                3: const pw.FlexColumnWidth(1.35),
                4: const pw.FlexColumnWidth(1.2),
                5: const pw.FlexColumnWidth(2.3),
                6: const pw.FlexColumnWidth(1.15),
                7: const pw.FlexColumnWidth(0.95),
              },
              alignments: {
                0: pw.Alignment.center,
                2: pw.Alignment.center,
                7: pw.Alignment.center,
              },
            ),
            pw.SizedBox(height: 16),
            pw.Text(
              '2. REKAP KINERJA STAF & BIDANG',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: darkText,
              ),
            ),
            pw.SizedBox(height: 6),
            buildTable(
              [
                'No',
                'Nama Personel',
                'Bidang / Unit Kerja',
                'Tiket Ditangani',
                'Tiket Selesai',
                'Tingkat Sukses',
              ],
              List.generate(staffList.length, (i) {
                final st = staffList[i];
                final rate = st.handled > 0
                    ? (st.resolved / st.handled * 100).toStringAsFixed(1)
                    : '0.0';
                return [
                  '${i + 1}',
                  st.nama,
                  st.bidang,
                  '${st.handled}',
                  '${st.resolved}',
                  '$rate%',
                ];
              }),
              widths: {
                0: const pw.FixedColumnWidth(20),
                1: const pw.FlexColumnWidth(1.6),
                2: const pw.FlexColumnWidth(1.8),
                3: const pw.FlexColumnWidth(1),
                4: const pw.FlexColumnWidth(1),
                5: const pw.FlexColumnWidth(1.1),
              },
              alignments: {
                0: pw.Alignment.center,
                3: pw.Alignment.center,
                4: pw.Alignment.center,
                5: pw.Alignment.center,
              },
            ),
            pw.SizedBox(height: 18),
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
                    pw.Text(
                      'Mengetahui,',
                      style: pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Kepala / Administrator Helpdesk',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey800,
                      ),
                    ),
                    pw.SizedBox(height: 36),
                    pw.Text(
                      (dicetakOleh == null || dicetakOleh.trim().isEmpty)
                          ? '( Administrator Helpdesk )'
                          : dicetakOleh.trim(),
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                    pw.Text(
                      'Dinas Komunikasi dan Informatika',
                      style: pw.TextStyle(
                        fontSize: 7.5,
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

class _StaffStat {
  _StaffStat({required this.nama, required this.bidang});

  final String nama;
  final String bidang;
  int handled = 0;
  int resolved = 0;
}
