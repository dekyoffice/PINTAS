import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final DateFormat _full = DateFormat('d MMMM yyyy, HH:mm');
  static final DateFormat _time = DateFormat('HH:mm');

  static String full(DateTime? date) {
    if (date == null) return '-';
    return _full.format(date.toLocal());
  }

  static String time(DateTime? date) {
    if (date == null) return '';
    return _time.format(date.toLocal());
  }

  static String chatTime(DateTime? date) {
    if (date == null) return '';
    return _time.format(date.toLocal());
  }

  static const _hari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  static const _bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// Label tanggal lengkap ala halaman chat web: "Senin, 30 November 2026".
  static String chatFullDay(DateTime? date) {
    if (date == null) return 'Hari Ini';
    final local = date.toLocal();
    return '${_hari[local.weekday - 1]}, ${local.day} ${_bulan[local.month - 1]} ${local.year}';
  }

  /// Tanggal ringkas ala Indonesia untuk chat beda hari: 09/09/26.
  /// Kosong jika pesan hari ini (cukup jamnya saja).
  static String chatDay(DateTime? date) {
    if (date == null) return '';
    final local = date.toLocal();
    final now = DateTime.now();
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      return '';
    }
    final yy = (local.year % 100).toString().padLeft(2, '0');
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/$yy';
  }

  static String durationShort(DateTime? created, DateTime? ended) {
    if (created == null || ended == null) return '-';
    final diff = ended.difference(created);
    final minutes = diff.inMinutes;
    if (minutes < 1) return '< 1 menit';
    if (minutes < 60) return '$minutes menit';
    final hours = diff.inHours;
    if (hours < 24) {
      final m = minutes % 60;
      return m > 0 ? '$hours j $m m' : '$hours jam';
    }
    final days = diff.inDays;
    final h = hours % 24;
    return h > 0 ? '$days hari $h jam' : '$days hari';
  }
}
