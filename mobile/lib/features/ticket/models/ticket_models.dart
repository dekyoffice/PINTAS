import 'package:flutter/material.dart';

class Category {
  const Category({this.id, this.namaKategori});

  final int? id;
  final String? namaKategori;

  factory Category.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const Category();
    return Category(
      id: json['id'] as int?,
      namaKategori: json['nama_kategori']?.toString(),
    );
  }
}

class Tim {
  const Tim({this.id, this.namaTim});

  final int? id;
  final String? namaTim;

  factory Tim.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const Tim();
    return Tim(id: json['id'] as int?, namaTim: json['nama_tim']?.toString());
  }
}

class Bidang {
  const Bidang({this.id, this.namaBidang, this.jumlahTim});

  final int? id;
  final String? namaBidang;
  final int? jumlahTim;

  factory Bidang.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const Bidang();
    return Bidang(
      id: json['id'] as int?,
      namaBidang: json['nama_bidang']?.toString(),
      jumlahTim: json['jumlah_tim'] as int?,
    );
  }
}

class BidangDetail {
  const BidangDetail({this.id, this.namaBidang, this.tims = const []});

  final int? id;
  final String? namaBidang;
  final List<BidangTim> tims;

  factory BidangDetail.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BidangDetail();
    final timsRaw = json['tims'];
    final tims = <BidangTim>[];
    if (timsRaw is List) {
      for (final item in timsRaw) {
        if (item is Map<String, dynamic>) {
          tims.add(BidangTim.fromJson(item));
        }
      }
    }
    return BidangDetail(
      id: json['id'] as int?,
      namaBidang: json['nama_bidang']?.toString(),
      tims: tims,
    );
  }
}

class BidangTim {
  const BidangTim({this.id, this.namaTim, this.anggota = const []});

  final int? id;
  final String? namaTim;
  final List<PegawaiRef> anggota;

  factory BidangTim.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BidangTim();
    final anggotaRaw = json['anggota'];
    final anggota = <PegawaiRef>[];
    if (anggotaRaw is List) {
      for (final item in anggotaRaw) {
        if (item is Map<String, dynamic>) {
          anggota.add(PegawaiRef.fromJson(item));
        }
      }
    }
    return BidangTim(
      id: json['id'] as int?,
      namaTim: json['nama_tim']?.toString(),
      anggota: anggota,
    );
  }
}

class PegawaiRef {
  const PegawaiRef({this.id, this.nama});

  final int? id;
  final String? nama;

  factory PegawaiRef.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PegawaiRef();
    return PegawaiRef(id: json['id'] as int?, nama: json['nama']?.toString());
  }
}

class Label {
  const Label({this.id, this.namaLabel, this.warna});

  final int? id;
  final String? namaLabel;
  final String? warna;

  Color get color {
    final hex = (warna ?? '#64748B').replaceAll('#', '');
    try {
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return const Color(0xFF64748B);
    }
  }

  factory Label.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const Label();
    return Label(
      id: json['id'] as int?,
      namaLabel: json['nama_label']?.toString() ?? json['label']?.toString(),
      warna: json['warna']?.toString(),
    );
  }
}

class Ticket {
  const Ticket({
    required this.id,
    required this.nomorTiket,
    required this.namaPemohon,
    this.nip,
    this.jabatan,
    required this.opd,
    required this.kabupatenKota,
    required this.nomorHp,
    this.email,
    this.kategori,
    this.currentTim,
    this.currentPegawai,
    required this.status,
    this.unreadCount = 0,
    this.lastMessage,
    this.lastMessageAt,
    this.closedAt,
    required this.createdAt,
    this.updatedAt,
    this.labels = const [],
    this.priority,
    this.hasRead = false,
    this.keluhan,
  });

  final int id;
  final String nomorTiket;
  final String namaPemohon;
  final String? nip;
  final String? jabatan;
  final String opd;
  final String kabupatenKota;
  final String nomorHp;
  final String? email;
  final Category? kategori;
  final Tim? currentTim;
  final PegawaiRef? currentPegawai;
  final String status;
  final int unreadCount;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final DateTime? closedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<Label> labels;
  final dynamic priority;
  final bool hasRead;
  final String? keluhan;

  bool get isClosed => status == 'selesai';
  bool get needReply => unreadCount > 0 && !isClosed;

  factory Ticket.fromJson(Map<String, dynamic> json) {
    return Ticket(
      id: json['id'] as int? ?? 0,
      nomorTiket: json['nomor_tiket']?.toString() ?? '',
      namaPemohon: json['nama_pemohon']?.toString() ?? '',
      nip: json['nip']?.toString(),
      jabatan: json['jabatan']?.toString(),
      opd: json['opd']?.toString() ?? '',
      kabupatenKota: json['kabupaten_kota']?.toString() ?? '',
      nomorHp: json['nomor_hp']?.toString() ?? '',
      email: json['email']?.toString(),
      kategori: Category.fromJson(json['kategori'] as Map<String, dynamic>?),
      currentTim: Tim.fromJson(json['current_tim'] as Map<String, dynamic>?),
      currentPegawai: json['current_pegawai'] == null
          ? null
          : PegawaiRef.fromJson(
              json['current_pegawai'] as Map<String, dynamic>,
            ),
      status: json['status']?.toString() ?? '',
      unreadCount: json['unread_count'] as int? ?? 0,
      lastMessage: json['last_message']?.toString(),
      lastMessageAt: DateTime.tryParse(
        json['last_message_at']?.toString() ?? '',
      ),
      closedAt: DateTime.tryParse(json['closed_at']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      labels: (json['labels'] is List)
          ? (json['labels'] as List)
                .whereType<Map<String, dynamic>>()
                .map((e) => Label.fromJson(e))
                .toList()
          : const [],
      priority: json['priority'],
      hasRead: json['has_read'] as bool? ?? false,
      keluhan: json['keluhan']?.toString(),
    );
  }
}

class Message {
  const Message({
    required this.id,
    required this.ticketId,
    required this.senderType,
    this.pegawai,
    required this.isiPesan,
    this.lampiran,
    required this.createdAt,
    this.deliveredAt,
    this.readAt,
  });

  final int id;
  final int ticketId;
  final String senderType;
  final PegawaiRef? pegawai;
  final String isiPesan;
  final String? lampiran;
  final DateTime? createdAt;
  final DateTime? deliveredAt;
  final DateTime? readAt;

  bool get fromPegawai => senderType == 'pegawai';
  bool get fromSistem => senderType == 'sistem';
  bool get isOutgoing => fromPegawai || fromSistem;
  bool get isRead => readAt != null;
  bool get isDelivered => deliveredAt != null || readAt != null;

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] as int? ?? 0,
      ticketId: json['ticket_id'] as int? ?? 0,
      senderType: json['sender_type']?.toString() ?? '',
      pegawai: PegawaiRef.fromJson(json['pegawai'] as Map<String, dynamic>?),
      isiPesan: json['isi_pesan']?.toString() ?? '',
      lampiran: json['lampiran']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      deliveredAt: DateTime.tryParse(json['delivered_at']?.toString() ?? ''),
      readAt: DateTime.tryParse(json['read_at']?.toString() ?? ''),
    );
  }
}

class PaginatedMeta {
  const PaginatedMeta({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  factory PaginatedMeta.fromJson(Map<String, dynamic> json) {
    return PaginatedMeta(
      currentPage: json['current_page'] as int? ?? 1,
      lastPage: json['last_page'] as int? ?? 1,
      perPage: json['per_page'] as int? ?? 15,
      total: json['total'] as int? ?? 0,
    );
  }
}
