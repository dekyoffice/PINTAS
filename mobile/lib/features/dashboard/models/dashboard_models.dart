class DurationInfo {
  const DurationInfo({
    required this.detik,
    required this.menit,
    required this.jam,
  });

  final int detik;
  final double menit;
  final double jam;

  factory DurationInfo.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DurationInfo(detik: 0, menit: 0, jam: 0);
    return DurationInfo(
      detik: (json['detik'] as num?)?.toInt() ?? 0,
      menit: (json['menit'] as num?)?.toDouble() ?? 0,
      jam: (json['jam'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DashboardSummary {
  const DashboardSummary({
    required this.totalTiket,
    required this.tiketBaru,
    required this.tiketBelumDikategorikan,
    required this.tiketDiproses,
    required this.tiketSelesai,
    this.rataRataRespons,
    this.rataRataPenyelesaian,
  });

  final int totalTiket;
  final int tiketBaru;
  final int tiketBelumDikategorikan;
  final int tiketDiproses;
  final int tiketSelesai;
  final DurationInfo? rataRataRespons;
  final DurationInfo? rataRataPenyelesaian;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      totalTiket: (json['total_tiket'] as num?)?.toInt() ?? 0,
      tiketBaru: (json['tiket_baru'] as num?)?.toInt() ?? 0,
      tiketBelumDikategorikan:
          (json['tiket_belum_dikategorikan'] as num?)?.toInt() ?? 0,
      tiketDiproses: (json['tiket_diproses'] as num?)?.toInt() ?? 0,
      tiketSelesai: (json['tiket_selesai'] as num?)?.toInt() ?? 0,
      rataRataRespons: DurationInfo.fromJson(
        json['rata_rata_waktu_respons'] as Map<String, dynamic>?,
      ),
      rataRataPenyelesaian: DurationInfo.fromJson(
        json['rata_rata_waktu_penyelesaian'] as Map<String, dynamic>?,
      ),
    );
  }
}

class DailyTotal {
  const DailyTotal({required this.tanggal, required this.total});

  final DateTime tanggal;
  final int total;

  factory DailyTotal.fromJson(Map<String, dynamic> json) {
    return DailyTotal(
      tanggal:
          DateTime.tryParse(json['tanggal']?.toString() ?? '') ??
          DateTime.now(),
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }
}

class WeeklyTotal {
  const WeeklyTotal({required this.minggu, required this.total});

  final DateTime minggu;
  final int total;

  factory WeeklyTotal.fromJson(Map<String, dynamic> json) {
    return WeeklyTotal(
      minggu:
          DateTime.tryParse(json['minggu']?.toString() ?? '') ?? DateTime.now(),
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }
}

class MonthlyTotal {
  const MonthlyTotal({required this.bulan, required this.total});

  final String bulan;
  final int total;

  factory MonthlyTotal.fromJson(Map<String, dynamic> json) {
    return MonthlyTotal(
      bulan: json['bulan']?.toString() ?? '',
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }
}

class YearlyTotal {
  const YearlyTotal({required this.tahun, required this.total});

  final String tahun;
  final int total;

  factory YearlyTotal.fromJson(Map<String, dynamic> json) {
    return YearlyTotal(
      tahun: json['tahun']?.toString() ?? '',
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }
}

class NamedCount {
  const NamedCount({required this.name, required this.total});

  final String name;
  final int total;

  factory NamedCount.fromJson(Map<String, dynamic> json) {
    return NamedCount(
      name:
          json['nama']?.toString() ??
          json['kategori']?.toString() ??
          json['tim']?.toString() ??
          json['pegawai']?.toString() ??
          json['name']?.toString() ??
          '-',
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }
}

class DashboardData {
  const DashboardData({required this.summary, required this.daily});

  final DashboardSummary summary;
  final List<DailyTotal> daily;
}

class StatisticsData {
  const StatisticsData({
    required this.daily,
    required this.weekly,
    required this.monthly,
    required this.yearly,
    required this.categories,
    required this.teams,
    required this.users,
  });

  final List<DailyTotal> daily;
  final List<WeeklyTotal> weekly;
  final List<MonthlyTotal> monthly;
  final List<YearlyTotal> yearly;
  final List<NamedCount> categories;
  final List<NamedCount> teams;
  final List<NamedCount> users;
}

/// Representasi ringkas satu tiket pada dashboard (tanpa relasi lengkap).
class OverviewTicket {
  const OverviewTicket({
    required this.id,
    this.nomorTiket = '',
    this.namaPemohon = '',
    this.opd,
    this.status = '',
    this.kategori,
    this.tim,
    this.pegawai,
    this.createdAt,
  });

  final int id;
  final String nomorTiket;
  final String namaPemohon;
  final String? opd;
  final String status;
  final String? kategori;
  final String? tim;
  final String? pegawai;
  final DateTime? createdAt;

  factory OverviewTicket.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OverviewTicket(id: 0);
    return OverviewTicket(
      id: json['id'] as int? ?? 0,
      nomorTiket: json['nomor_tiket']?.toString() ?? '',
      namaPemohon: json['nama_pemohon']?.toString() ?? '',
      opd: json['opd']?.toString(),
      status: json['status']?.toString() ?? '',
      kategori: json['kategori']?.toString(),
      tim: json['tim']?.toString(),
      pegawai: json['pegawai']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

/// Tiket pada bagian "Perlu Perhatian" beserta lama menunggu & level.
class AttentionTicket extends OverviewTicket {
  const AttentionTicket({
    required super.id,
    super.nomorTiket,
    super.namaPemohon,
    super.opd,
    super.status,
    super.kategori,
    super.tim,
    super.pegawai,
    super.createdAt,
    required this.menitTunggu,
    required this.level,
  });

  final int menitTunggu;
  final String level;

  bool get isMendesak => level == 'mendesak';
  bool get isPerhatian => level == 'perhatian';

  factory AttentionTicket.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const AttentionTicket(id: 0, menitTunggu: 0, level: 'normal');
    }
    return AttentionTicket(
      id: json['id'] as int? ?? 0,
      nomorTiket: json['nomor_tiket']?.toString() ?? '',
      namaPemohon: json['nama_pemohon']?.toString() ?? '',
      opd: json['opd']?.toString(),
      status: json['status']?.toString() ?? '',
      kategori: json['kategori']?.toString(),
      tim: json['tim']?.toString(),
      pegawai: json['pegawai']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      menitTunggu: (json['menit_tunggu'] as num?)?.toInt() ?? 0,
      level: json['level']?.toString() ?? 'normal',
    );
  }
}

/// Tiket yang dialihkan ke tim pengguna.
class TransferredTicket {
  const TransferredTicket({
    required this.id,
    this.ticketId,
    this.nomorTiket,
    this.namaPemohon,
    this.status,
    this.dariTim,
    this.keTim,
    this.alasan,
    this.oleh,
    this.createdAt,
  });

  final int id;
  final int? ticketId;
  final String? nomorTiket;
  final String? namaPemohon;
  final String? status;
  final String? dariTim;
  final String? keTim;
  final String? alasan;
  final String? oleh;
  final DateTime? createdAt;

  factory TransferredTicket.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const TransferredTicket(id: 0);
    return TransferredTicket(
      id: json['id'] as int? ?? 0,
      ticketId: json['ticket_id'] as int?,
      nomorTiket: json['nomor_tiket']?.toString(),
      namaPemohon: json['nama_pemohon']?.toString(),
      status: json['status']?.toString(),
      dariTim: json['dari_tim']?.toString(),
      keTim: json['ke_tim']?.toString(),
      alasan: json['alasan']?.toString(),
      oleh: json['oleh']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

/// Aktivitas terbaru pada sistem.
class ActivityItem {
  const ActivityItem({
    required this.id,
    this.aktivitas = '',
    this.deskripsi = '',
    this.pegawai,
    this.tiket,
    this.createdAt,
    this.waktu,
  });

  final int id;
  final String aktivitas;
  final String deskripsi;
  final String? pegawai;
  final String? tiket;
  final DateTime? createdAt;
  final String? waktu;

  factory ActivityItem.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ActivityItem(id: 0);
    return ActivityItem(
      id: json['id'] as int? ?? 0,
      aktivitas: json['aktivitas']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString() ?? '',
      pegawai: json['pegawai']?.toString(),
      tiket: json['tiket']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      waktu: json['waktu']?.toString(),
    );
  }
}

/// Ringkasan tiket per bidang.
class BidangSummary {
  const BidangSummary({
    required this.id,
    this.namaBidang = '',
    this.total = 0,
    this.baru = 0,
    this.diproses = 0,
    this.selesai = 0,
  });

  final int id;
  final String namaBidang;
  final int total;
  final int baru;
  final int diproses;
  final int selesai;

  factory BidangSummary.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BidangSummary(id: 0);
    return BidangSummary(
      id: json['id'] as int? ?? 0,
      namaBidang: json['nama_bidang']?.toString() ?? '',
      total: (json['total'] as num?)?.toInt() ?? 0,
      baru: (json['baru'] as num?)?.toInt() ?? 0,
      diproses: (json['diproses'] as num?)?.toInt() ?? 0,
      selesai: (json['selesai'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Data terpadu Dashboard Utama.
class DashboardOverview {
  const DashboardOverview({
    this.summary = const DashboardSummary(
      totalTiket: 0,
      tiketBaru: 0,
      tiketBelumDikategorikan: 0,
      tiketDiproses: 0,
      tiketSelesai: 0,
    ),
    this.selesaiHariIni = 0,
    this.tiketSayaCount = 0,
    this.tiketBaru = const [],
    this.perluPerhatian = const [],
    this.tiketSaya = const [],
    this.tiketDialihkan = const [],
    this.aktivitas = const [],
    this.ringkasanBidang = const [],
    this.tren = const [],
  });

  final DashboardSummary summary;
  final int selesaiHariIni;
  final int tiketSayaCount;
  final List<OverviewTicket> tiketBaru;
  final List<AttentionTicket> perluPerhatian;
  final List<OverviewTicket> tiketSaya;
  final List<TransferredTicket> tiketDialihkan;
  final List<ActivityItem> aktivitas;
  final List<BidangSummary> ringkasanBidang;
  final List<DailyTotal> tren;

  factory DashboardOverview.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DashboardOverview();
    return DashboardOverview(
      summary: DashboardSummary.fromJson(
        json['summary'] as Map<String, dynamic>? ?? {},
      ),
      selesaiHariIni: (json['selesai_hari_ini'] as num?)?.toInt() ?? 0,
      tiketSayaCount: (json['tiket_saya_count'] as num?)?.toInt() ?? 0,
      tiketBaru: _listFromJson(json['tiket_baru'], OverviewTicket.fromJson),
      perluPerhatian: _listFromJson(
        json['perlu_perhatian'],
        AttentionTicket.fromJson,
      ),
      tiketSaya: _listFromJson(json['tiket_saya'], OverviewTicket.fromJson),
      tiketDialihkan: _listFromJson(
        json['tiket_dialihkan'],
        TransferredTicket.fromJson,
      ),
      aktivitas: _listFromJson(json['aktivitas'], ActivityItem.fromJson),
      ringkasanBidang: _listFromJson(
        json['ringkasan_bidang'],
        BidangSummary.fromJson,
      ),
      tren: _listFromJson(json['tren'], DailyTotal.fromJson),
    );
  }
}

/// Status tim pada Dashboard Bidang.
class TimStatus {
  const TimStatus({
    required this.id,
    this.namaTim = '',
    this.jumlahAnggota = 0,
    this.anggotaAktif = 0,
  });

  final int id;
  final String namaTim;
  final int jumlahAnggota;
  final int anggotaAktif;

  factory TimStatus.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const TimStatus(id: 0);
    return TimStatus(
      id: json['id'] as int? ?? 0,
      namaTim: json['nama_tim']?.toString() ?? '',
      jumlahAnggota: (json['jumlah_anggota'] as num?)?.toInt() ?? 0,
      anggotaAktif: (json['anggota_aktif'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Performa tiket per tim (Dashboard Bidang).
class TimPerformance {
  const TimPerformance({
    this.tim = '',
    this.timId,
    this.tiket = 0,
    this.selesai = 0,
    this.progres = 0,
  });

  final String tim;
  final int? timId;
  final int tiket;
  final int selesai;
  final double progres;

  factory TimPerformance.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const TimPerformance();
    return TimPerformance(
      tim: json['tim']?.toString() ?? '',
      timId: json['tim_id'] as int?,
      tiket: (json['tiket'] as num?)?.toInt() ?? 0,
      selesai: (json['selesai'] as num?)?.toInt() ?? 0,
      progres: (json['progres'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Performa tiket per pegawai (Dashboard Bidang).
class PegawaiPerformance {
  const PegawaiPerformance({
    this.pegawai = '',
    this.tim,
    this.tiket = 0,
    this.selesai = 0,
    this.progres = 0,
  });

  final String pegawai;
  final String? tim;
  final int tiket;
  final int selesai;
  final double progres;

  factory PegawaiPerformance.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PegawaiPerformance();
    return PegawaiPerformance(
      pegawai: json['pegawai']?.toString() ?? '',
      tim: json['tim']?.toString(),
      tiket: (json['tiket'] as num?)?.toInt() ?? 0,
      selesai: (json['selesai'] as num?)?.toInt() ?? 0,
      progres: (json['progres'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Jumlah tiket per kategori (Dashboard Bidang).
class KategoriCount {
  const KategoriCount({this.kategori = '', this.total = 0});

  final String kategori;
  final int total;

  factory KategoriCount.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const KategoriCount();
    return KategoriCount(
      kategori: json['kategori']?.toString() ?? '',
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Data terpadu Dashboard Bidang.
class BidangDashboard {
  const BidangDashboard({
    this.bidangId,
    this.namaBidang = '',
    this.ringkasan = const DashboardSummary(
      totalTiket: 0,
      tiketBaru: 0,
      tiketBelumDikategorikan: 0,
      tiketDiproses: 0,
      tiketSelesai: 0,
    ),
    this.tiketSayaCount = 0,
    this.tiketBaru = const [],
    this.tiketAktif = const [],
    this.perluPerhatian = const [],
    this.statusTim = const [],
    this.performaTim = const [],
    this.performaPegawai = const [],
    this.tren = const [],
    this.kategori = const [],
  });

  final int? bidangId;
  final String namaBidang;
  final DashboardSummary ringkasan;
  final int tiketSayaCount;
  final List<OverviewTicket> tiketBaru;
  final List<OverviewTicket> tiketAktif;
  final List<AttentionTicket> perluPerhatian;
  final List<TimStatus> statusTim;
  final List<TimPerformance> performaTim;
  final List<PegawaiPerformance> performaPegawai;
  final List<DailyTotal> tren;
  final List<KategoriCount> kategori;

  factory BidangDashboard.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BidangDashboard();
    final bidang = json['bidang'] as Map<String, dynamic>?;
    return BidangDashboard(
      bidangId: bidang?['id'] as int?,
      namaBidang: bidang?['nama_bidang']?.toString() ?? '',
      ringkasan: DashboardSummary.fromJson(
        json['ringkasan'] as Map<String, dynamic>? ?? {},
      ),
      tiketSayaCount: (json['tiket_saya_count'] as num?)?.toInt() ?? 0,
      tiketBaru: _listFromJson(json['tiket_baru'], OverviewTicket.fromJson),
      tiketAktif: _listFromJson(json['tiket_aktif'], OverviewTicket.fromJson),
      perluPerhatian: _listFromJson(
        json['perlu_perhatian'],
        AttentionTicket.fromJson,
      ),
      statusTim: _listFromJson(json['status_tim'], TimStatus.fromJson),
      performaTim: _listFromJson(json['performa_tim'], TimPerformance.fromJson),
      performaPegawai: _listFromJson(
        json['performa_pegawai'],
        PegawaiPerformance.fromJson,
      ),
      tren: _listFromJson(json['tren'], DailyTotal.fromJson),
      kategori: _listFromJson(json['kategori'], KategoriCount.fromJson),
    );
  }
}

List<T> _listFromJson<T>(
  dynamic data,
  T Function(Map<String, dynamic>) fromJson,
) {
  final result = <T>[];
  if (data is List) {
    for (final item in data) {
      if (item is Map<String, dynamic>) {
        result.add(fromJson(item));
      }
    }
  }
  return result;
}
