class AdminUser {
  const AdminUser({
    required this.id,
    required this.nama,
    required this.email,
    this.nip,
    this.jabatan,
    required this.role,
    required this.statusAktif,
    this.timId,
    this.timNama,
  });

  final int id;
  final String nama;
  final String email;
  final String? nip;
  final String? jabatan;
  final String role;
  final bool statusAktif;
  final int? timId;
  final String? timNama;

  factory AdminUser.fromJson(Map<String, dynamic>? json) {
    if (json == null)
      return const AdminUser(
        id: 0,
        nama: '',
        email: '',
        role: '',
        statusAktif: true,
      );
    return AdminUser(
      id: json['id'] as int? ?? 0,
      nama: json['nama']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      nip: json['nip']?.toString(),
      jabatan: json['jabatan']?.toString(),
      role: json['role']?.toString() ?? '',
      statusAktif: json['status_aktif'] as bool? ?? true,
      timId: (json['tim'] as Map<String, dynamic>?)?['id'] as int?,
      timNama: (json['tim'] as Map<String, dynamic>?)?['nama_tim']?.toString(),
    );
  }
}

class AdminTim {
  const AdminTim({
    required this.id,
    required this.namaTim,
    this.deskripsi,
    this.bidangId,
    this.bidangNama,
    this.jumlahAnggota = 0,
  });

  final int id;
  final String namaTim;
  final String? deskripsi;
  final int? bidangId;
  final String? bidangNama;
  final int jumlahAnggota;

  factory AdminTim.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AdminTim(id: 0, namaTim: '');
    return AdminTim(
      id: json['id'] as int? ?? 0,
      namaTim: json['nama_tim']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString(),
      bidangId: (json['bidang'] as Map<String, dynamic>?)?['id'] as int?,
      bidangNama: (json['bidang'] as Map<String, dynamic>?)?['nama_bidang']
          ?.toString(),
      jumlahAnggota: json['jumlah_anggota'] as int? ?? 0,
    );
  }
}

class AdminBidang {
  const AdminBidang({
    required this.id,
    required this.namaBidang,
    this.jumlahTim = 0,
  });

  final int id;
  final String namaBidang;
  final int jumlahTim;

  factory AdminBidang.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AdminBidang(id: 0, namaBidang: '');
    return AdminBidang(
      id: json['id'] as int? ?? 0,
      namaBidang: json['nama_bidang']?.toString() ?? '',
      jumlahTim: json['jumlah_tim'] as int? ?? 0,
    );
  }
}

class AdminCategory {
  const AdminCategory({
    required this.id,
    required this.namaKategori,
    this.bidangId,
    this.bidangNama,
    this.defaultTimId,
    this.defaultTimNama,
    this.statusAktif = true,
  });

  final int id;
  final String namaKategori;
  final int? bidangId;
  final String? bidangNama;
  final int? defaultTimId;
  final String? defaultTimNama;
  final bool statusAktif;

  factory AdminCategory.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AdminCategory(id: 0, namaKategori: '');
    return AdminCategory(
      id: json['id'] as int? ?? 0,
      namaKategori: json['nama_kategori']?.toString() ?? '',
      statusAktif: json['status_aktif'] as bool? ?? true,
      bidangId: (json['bidang'] as Map<String, dynamic>?)?['id'] as int?,
      bidangNama: (json['bidang'] as Map<String, dynamic>?)?['nama_bidang']
          ?.toString(),
      defaultTimId:
          (json['default_tim'] as Map<String, dynamic>?)?['id'] as int?,
      defaultTimNama:
          (json['default_tim'] as Map<String, dynamic>?)?['nama_tim']
              ?.toString(),
    );
  }
}

class AdminActivityLog {
  const AdminActivityLog({
    required this.id,
    this.aktivitas = '',
    this.deskripsi = '',
    this.pegawai,
    this.pegawaiId,
    this.pegawaiRole,
    this.bidang,
    this.tim,
    this.tiket,
    this.ipAddress,
    this.userAgent,
    this.metadata,
    this.createdAt,
    this.waktu,
  });

  final int id;
  final String aktivitas;
  final String deskripsi;
  final String? pegawai;
  final int? pegawaiId;
  final String? pegawaiRole;
  final String? bidang;
  final String? tim;
  final String? tiket;
  final String? ipAddress;
  final String? userAgent;
  final Map<String, dynamic>? metadata;
  final DateTime? createdAt;
  final String? waktu;

  factory AdminActivityLog.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AdminActivityLog(id: 0);
    final meta = json['metadata'];
    return AdminActivityLog(
      id: json['id'] as int? ?? 0,
      aktivitas: json['aktivitas']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString() ?? '',
      pegawai: json['pegawai']?.toString(),
      pegawaiId: json['pegawai_id'] as int?,
      pegawaiRole: json['pegawai_role']?.toString(),
      bidang: json['bidang']?.toString(),
      tim: json['tim']?.toString(),
      tiket: json['tiket']?.toString(),
      ipAddress: json['ip_address']?.toString(),
      userAgent: json['user_agent']?.toString(),
      metadata: meta is Map<String, dynamic> ? meta : null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      waktu: json['waktu']?.toString(),
    );
  }
}

class ActivityLogPage {
  const ActivityLogPage({
    this.items = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
  });

  final List<AdminActivityLog> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  factory ActivityLogPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final meta = json['meta'] as Map<String, dynamic>?;
    final items = <AdminActivityLog>[];
    if (data is List) {
      for (final item in data) {
        if (item is Map<String, dynamic>) {
          items.add(AdminActivityLog.fromJson(item));
        }
      }
    }
    return ActivityLogPage(
      items: items,
      currentPage: meta?['current_page'] as int? ?? 1,
      lastPage: meta?['last_page'] as int? ?? 1,
      total: meta?['total'] as int? ?? items.length,
    );
  }
}

class TimDetail {
  const TimDetail({
    required this.id,
    required this.namaTim,
    this.deskripsi,
    this.bidangNama,
    this.jumlahAnggota = 0,
    this.anggota = const [],
  });

  final int id;
  final String namaTim;
  final String? deskripsi;
  final String? bidangNama;
  final int jumlahAnggota;
  final List<AdminUser> anggota;

  factory TimDetail.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const TimDetail(id: 0, namaTim: '');
    final rawAnggota = json['anggota'];
    final anggota = <AdminUser>[];
    if (rawAnggota is List) {
      for (final item in rawAnggota) {
        if (item is Map<String, dynamic>) {
          anggota.add(AdminUser.fromJson(item));
        }
      }
    }
    return TimDetail(
      id: json['id'] as int? ?? 0,
      namaTim: json['nama_tim']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString(),
      bidangNama: (json['bidang'] as Map<String, dynamic>?)?['nama_bidang']
          ?.toString(),
      jumlahAnggota: json['jumlah_anggota'] as int? ?? anggota.length,
      anggota: anggota,
    );
  }
}

class BidangTim {
  const BidangTim({
    required this.id,
    required this.namaTim,
    this.jumlahAnggota = 0,
    this.anggota = const [],
  });

  final int id;
  final String namaTim;
  final int jumlahAnggota;
  final List<AdminUser> anggota;

  factory BidangTim.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BidangTim(id: 0, namaTim: '');
    final rawAnggota = json['anggota'];
    final anggota = <AdminUser>[];
    if (rawAnggota is List) {
      for (final item in rawAnggota) {
        if (item is Map<String, dynamic>) {
          anggota.add(AdminUser.fromJson(item));
        }
      }
    }
    return BidangTim(
      id: json['id'] as int? ?? 0,
      namaTim: json['nama_tim']?.toString() ?? '',
      jumlahAnggota: json['jumlah_anggota'] as int? ?? anggota.length,
      anggota: anggota,
    );
  }
}

class BidangDetail {
  const BidangDetail({
    required this.id,
    required this.namaBidang,
    this.jumlahTim = 0,
    this.jumlahAnggota = 0,
    this.tims = const [],
    this.anggota = const [],
  });

  final int id;
  final String namaBidang;
  final int jumlahTim;
  final int jumlahAnggota;
  final List<BidangTim> tims;
  final List<AdminUser> anggota;

  factory BidangDetail.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BidangDetail(id: 0, namaBidang: '');
    final rawTims = json['tims'];
    final tims = <BidangTim>[];
    if (rawTims is List) {
      for (final item in rawTims) {
        if (item is Map<String, dynamic>) {
          tims.add(BidangTim.fromJson(item));
        }
      }
    }
    final rawAnggota = json['anggota'];
    final anggota = <AdminUser>[];
    if (rawAnggota is List) {
      for (final item in rawAnggota) {
        if (item is Map<String, dynamic>) {
          anggota.add(AdminUser.fromJson(item));
        }
      }
    }
    return BidangDetail(
      id: json['id'] as int? ?? 0,
      namaBidang: json['nama_bidang']?.toString() ?? '',
      jumlahTim: json['jumlah_tim'] as int? ?? tims.length,
      jumlahAnggota: json['jumlah_anggota'] as int? ?? anggota.length,
      tims: tims,
      anggota: anggota,
    );
  }
}

class AdminChatbotMessage {
  const AdminChatbotMessage({
    required this.id,
    required this.key,
    required this.label,
    required this.body,
    required this.isActive,
  });

  final int id;
  final String key;
  final String label;
  final String body;
  final bool isActive;

  factory AdminChatbotMessage.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const AdminChatbotMessage(
        id: 0,
        key: '',
        label: '',
        body: '',
        isActive: true,
      );
    }
    return AdminChatbotMessage(
      id: json['id'] as int? ?? 0,
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}

class AdminChatbotSettings {
  const AdminChatbotSettings({
    required this.officeStart,
    required this.officeEnd,
  });

  final String officeStart;
  final String officeEnd;

  factory AdminChatbotSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const AdminChatbotSettings(
        officeStart: '07:15',
        officeEnd: '15:45',
      );
    }
    return AdminChatbotSettings(
      officeStart: json['office_start']?.toString() ?? '07:15',
      officeEnd: json['office_end']?.toString() ?? '15:45',
    );
  }

  String get displayRange =>
      '${officeStart.replaceAll(':', '.')} - ${officeEnd.replaceAll(':', '.')} WIB';
}
