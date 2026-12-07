import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../models/ticket_models.dart';

class TicketPage {
  const TicketPage({required this.items, required this.meta});

  final List<Ticket> items;
  final PaginatedMeta meta;
}

class TicketFilter {
  const TicketFilter({
    this.status,
    this.kategori,
    this.tim,
    this.bidang,
    this.tanggal,
    this.startDate,
    this.endDate,
    this.opd,
    this.lokasi,
    this.search,
    this.sort,
    this.unassigned = false,
    this.mine = false,
    this.page = 1,
  });

  final String? status;
  final int? kategori;
  final int? tim;
  final int? bidang;
  final String? tanggal;
  final String? startDate;
  final String? endDate;
  final String? opd;
  final String? lokasi;
  final String? search;
  final String? sort;
  final bool unassigned;
  final bool mine;
  final int page;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TicketFilter &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          kategori == other.kategori &&
          tim == other.tim &&
          bidang == other.bidang &&
          tanggal == other.tanggal &&
          startDate == other.startDate &&
          endDate == other.endDate &&
          opd == other.opd &&
          lokasi == other.lokasi &&
          search == other.search &&
          sort == other.sort &&
          unassigned == other.unassigned &&
          mine == other.mine &&
          page == other.page;

  @override
  int get hashCode => Object.hash(
    status,
    kategori,
    tim,
    bidang,
    tanggal,
    startDate,
    endDate,
    opd,
    lokasi,
    search,
    sort,
    unassigned,
    mine,
    page,
  );

  Map<String, dynamic> toQuery() {
    return {
      if (status != null && status!.isNotEmpty) 'status': status,
      if (kategori != null) 'kategori': kategori,
      if (tim != null) 'tim': tim,
      if (bidang != null) 'bidang': bidang,
      if (tanggal != null && tanggal!.isNotEmpty) 'tanggal': tanggal,
      if (startDate != null && startDate!.isNotEmpty) 'start_date': startDate,
      if (endDate != null && endDate!.isNotEmpty) 'end_date': endDate,
      if (opd != null && opd!.isNotEmpty) 'opd': opd,
      if (lokasi != null && lokasi!.isNotEmpty) 'lokasi': lokasi,
      if (search != null && search!.isNotEmpty) 'search': search,
      if (sort != null && sort!.isNotEmpty) 'sort': sort,
      if (unassigned) 'unassigned': '1',
      if (mine) 'mine': '1',
      'per_page': 20,
      'page': page,
    };
  }

  TicketFilter copyWith({
    String? status,
    int? kategori,
    int? tim,
    int? bidang,
    String? tanggal,
    String? startDate,
    String? endDate,
    String? opd,
    String? lokasi,
    String? search,
    String? sort,
    bool? unassigned,
    bool? mine,
    int? page,
    bool clearSearch = false,
    bool clearStatus = false,
    bool clearSort = false,
  }) {
    return TicketFilter(
      status: clearStatus ? null : (status ?? this.status),
      kategori: kategori ?? this.kategori,
      tim: tim ?? this.tim,
      bidang: bidang ?? this.bidang,
      tanggal: tanggal ?? this.tanggal,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      opd: opd ?? this.opd,
      lokasi: lokasi ?? this.lokasi,
      search: clearSearch ? null : (search ?? this.search),
      sort: clearSort ? null : (sort ?? this.sort),
      unassigned: unassigned ?? this.unassigned,
      mine: mine ?? this.mine,
      page: page ?? this.page,
    );
  }
}

class TicketRepository {
  const TicketRepository(this._api);

  final ApiClient _api;

  Future<TicketPage> fetchTickets(TicketFilter filter) async {
    final response = await _api.get(
      '/tickets',
      queryParameters: filter.toQuery(),
    );
    final data = response['data'];
    final meta = PaginatedMeta.fromJson(
      response['meta'] as Map<String, dynamic>? ?? {},
    );
    final items = <Ticket>[];
    if (data is List) {
      for (final item in data) {
        if (item is Map<String, dynamic>) {
          items.add(Ticket.fromJson(item));
        }
      }
    }
    return TicketPage(items: items, meta: meta);
  }

  Future<Ticket> fetchTicket(int id) async {
    final response = await _api.get('/tickets/$id');
    return Ticket.fromJson(response['data'] as Map<String, dynamic>? ?? {});
  }

  Future<List<Category>> fetchCategories() async {
    final response = await _api.get('/categories');
    final data = response['data'];
    final items = <Category>[];
    if (data is List) {
      for (final item in data) {
        if (item is Map<String, dynamic>) {
          items.add(Category.fromJson(item));
        }
      }
    }
    return items;
  }

  Future<List<Message>> fetchMessages(int ticketId) async {
    final response = await _api.get('/tickets/$ticketId/messages');
    final data = response['data'];
    final messages = <Message>[];
    if (data is List) {
      for (final item in data) {
        if (item is Map<String, dynamic>) {
          messages.add(Message.fromJson(item));
        }
      }
    }
    messages.sort((a, b) {
      final at = a.createdAt;
      final bt = b.createdAt;
      if (at == null || bt == null) return 0;
      return at.compareTo(bt);
    });
    return messages;
  }

  Future<Message> sendMessage(
    int ticketId, {
    required String senderType,
    required String isiPesan,
    String? lampiran,
  }) async {
    final response = await _api.post(
      '/tickets/$ticketId/messages',
      data: {
        'sender_type': senderType,
        'isi_pesan': isiPesan,
        if (lampiran != null) 'lampiran': lampiran,
      },
    );
    return Message.fromJson(response['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Ticket> takeOver(int ticketId) async {
    final response = await _api.post('/tickets/$ticketId/takeover');
    return Ticket.fromJson(response['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Ticket> transfer(
    int ticketId, {
    required int toTimId,
    required int kategoriId,
    String? alasan,
  }) async {
    final response = await _api.post(
      '/tickets/$ticketId/transfer',
      data: {
        'to_tim_id': toTimId,
        'kategori_id': kategoriId,
        if (alasan != null && alasan.isNotEmpty) 'alasan_oper': alasan,
      },
    );
    return Ticket.fromJson(response['data'] as Map<String, dynamic>? ?? {});
  }

  Future<List<Bidang>> fetchBidang() async {
    final response = await _api.get('/bidang');
    final data = response['data'];
    final list = <Bidang>[];
    if (data is List) {
      for (final item in data) {
        if (item is Map<String, dynamic>) {
          list.add(Bidang.fromJson(item));
        }
      }
    }
    return list;
  }

  Future<BidangDetail> fetchBidangDetail(int id) async {
    final response = await _api.get('/bidang/$id');
    return BidangDetail.fromJson(
      response['data'] as Map<String, dynamic>? ?? {},
    );
  }

  Future<Ticket> closeTicket(int ticketId) async {
    final response = await _api.post('/tickets/$ticketId/close');
    return Ticket.fromJson(response['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Ticket> returnToUnassigned(int ticketId) async {
    final response = await _api.post('/tickets/$ticketId/return');
    return Ticket.fromJson(response['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Ticket> updateTicket(
    int ticketId, {
    int? kategoriId,
    int? priorityId,
    String? namaPemohon,
    String? nip,
    String? jabatan,
    String? opd,
    String? kabupatenKota,
    String? nomorHp,
    String? email,
  }) async {
    final response = await _api.put(
      '/tickets/$ticketId',
      data: {
        if (kategoriId != null) 'kategori_id': kategoriId,
        if (priorityId != null) 'priority_id': priorityId,
        if (namaPemohon != null) 'nama_pemohon': namaPemohon,
        if (nip != null) 'nip': nip,
        if (jabatan != null) 'jabatan': jabatan,
        if (opd != null) 'opd': opd,
        if (kabupatenKota != null) 'kabupaten_kota': kabupatenKota,
        if (nomorHp != null) 'nomor_hp': nomorHp,
        if (email != null) 'email': email,
      },
    );
    return Ticket.fromJson(response['data'] as Map<String, dynamic>? ?? {});
  }

  Future<List<Label>> fetchLabels() async {
    final response = await _api.get('/labels');
    final data = response['data'];
    final list = <Label>[];
    if (data is List) {
      for (final item in data) {
        if (item is Map<String, dynamic>) {
          list.add(Label.fromJson(item));
        }
      }
    }
    return list;
  }

  Future<void> attachLabels(int ticketId, List<int> labelIds) async {
    await _api.post('/tickets/$ticketId/labels', data: {'label_ids': labelIds});
  }

  Future<void> detachLabel(int ticketId, int labelId) async {
    await _api.delete('/tickets/$ticketId/labels/$labelId');
  }

  Future<String> uploadAttachment({
    required String filePath,
    required String fileName,
  }) async {
    final bytes = await File(filePath).readAsBytes();
    final multipart = MultipartFile.fromBytes(bytes, filename: fileName);
    final response = await _api.postMultipart('/upload', file: multipart);
    return response['data']?['url']?.toString() ?? '';
  }
}
