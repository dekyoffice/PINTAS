import '../../../core/api/api_client.dart';
import '../models/admin_models.dart';

class AdminRepository {
  const AdminRepository(this._api);

  final ApiClient _api;

  Future<List<AdminUser>> fetchUsers({String? search}) async {
    final response = await _api.get(
      '/users',
      queryParameters: {
        if (search != null && search.isNotEmpty) 'search': search,
        'per_page': 100,
      },
    );
    return _list<AdminUser>(response['data'], AdminUser.fromJson);
  }

  Future<AdminUser> createUser({
    required String nama,
    required String email,
    required String password,
    required String role,
    int? timId,
    String? nip,
    String? jabatan,
    bool statusAktif = true,
  }) async {
    final response = await _api.post(
      '/users',
      data: {
        'name': nama,
        'email': email,
        'password': password,
        'role': role,
        'tim_id': timId,
        'nip': nip,
        'jabatan': jabatan,
        'status_aktif': statusAktif,
      },
    );
    return AdminUser.fromJson(response['data'] as Map<String, dynamic>?);
  }

  Future<AdminUser> updateUser(
    int id, {
    required String nama,
    required String email,
    required String role,
    String? password,
    int? timId,
    String? nip,
    String? jabatan,
    bool statusAktif = true,
  }) async {
    final response = await _api.put(
      '/users/$id',
      data: {
        'name': nama,
        'email': email,
        'password': password,
        'role': role,
        'tim_id': timId,
        'nip': nip,
        'jabatan': jabatan,
        'status_aktif': statusAktif,
      },
    );
    return AdminUser.fromJson(response['data'] as Map<String, dynamic>?);
  }

  Future<ActivityLogPage> fetchActivityLogs({
    String? search,
    String? jenis,
    String? dateFrom,
    String? dateTo,
    int? pegawaiId,
    int? bidangId,
    int? timId,
    String sort = 'desc',
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await _api.get(
      '/activity-logs',
      queryParameters: {
        if (search != null && search.isNotEmpty) 'search': search,
        if (jenis != null && jenis.isNotEmpty) 'jenis': jenis,
        if (dateFrom != null) 'date_from': dateFrom,
        if (dateTo != null) 'date_to': dateTo,
        if (pegawaiId != null) 'pegawai_id': pegawaiId,
        if (bidangId != null) 'bidang_id': bidangId,
        if (timId != null) 'tim_id': timId,
        'sort': sort,
        'page': page,
        'per_page': perPage,
      },
    );
    return ActivityLogPage.fromJson(response);
  }

  Future<List<int>> exportActivityLogsCsv({
    String? search,
    String? jenis,
    String? dateFrom,
    String? dateTo,
    int? pegawaiId,
    int? bidangId,
    int? timId,
    String sort = 'desc',
  }) async {
    return _api.getBytes(
      '/activity-logs/export',
      queryParameters: {
        if (search != null && search.isNotEmpty) 'search': search,
        if (jenis != null && jenis.isNotEmpty) 'jenis': jenis,
        if (dateFrom != null) 'date_from': dateFrom,
        if (dateTo != null) 'date_to': dateTo,
        if (pegawaiId != null) 'pegawai_id': pegawaiId,
        if (bidangId != null) 'bidang_id': bidangId,
        if (timId != null) 'tim_id': timId,
        'sort': sort,
      },
    );
  }

  Future<void> deleteUser(int id) async {
    await _api.delete('/users/$id');
  }

  Future<List<AdminTim>> fetchTims() async {
    final response = await _api.get('/tims');
    return _list<AdminTim>(response['data'], AdminTim.fromJson);
  }

  Future<TimDetail> fetchTimDetail(int id) async {
    final response = await _api.get('/tims/$id');
    return TimDetail.fromJson(response['data'] as Map<String, dynamic>?);
  }

  Future<AdminTim> createTim({
    required String namaTim,
    String? deskripsi,
    int? bidangId,
  }) async {
    final response = await _api.post(
      '/tims',
      data: {
        'nama_tim': namaTim,
        'deskripsi': deskripsi,
        'bidang_id': bidangId,
      },
    );
    return AdminTim.fromJson(response['data'] as Map<String, dynamic>?);
  }

  Future<AdminTim> updateTim(
    int id, {
    required String namaTim,
    String? deskripsi,
    int? bidangId,
  }) async {
    final response = await _api.put(
      '/tims/$id',
      data: {
        'nama_tim': namaTim,
        'deskripsi': deskripsi,
        'bidang_id': bidangId,
      },
    );
    return AdminTim.fromJson(response['data'] as Map<String, dynamic>?);
  }

  Future<void> deleteTim(int id) async {
    await _api.delete('/tims/$id');
  }

  Future<List<AdminBidang>> fetchBidang() async {
    final response = await _api.get('/bidang');
    return _list<AdminBidang>(response['data'], AdminBidang.fromJson);
  }

  Future<BidangDetail> fetchBidangDetail(int id) async {
    final response = await _api.get('/bidang/$id');
    return BidangDetail.fromJson(response['data'] as Map<String, dynamic>?);
  }

  Future<AdminBidang> createBidang(String namaBidang) async {
    final response = await _api.post(
      '/bidang',
      data: {'nama_bidang': namaBidang},
    );
    return AdminBidang.fromJson(response['data'] as Map<String, dynamic>?);
  }

  Future<AdminBidang> updateBidang(int id, String namaBidang) async {
    final response = await _api.put(
      '/bidang/$id',
      data: {'nama_bidang': namaBidang},
    );
    return AdminBidang.fromJson(response['data'] as Map<String, dynamic>?);
  }

  Future<void> deleteBidang(int id) async {
    await _api.delete('/bidang/$id');
  }

  Future<List<AdminCategory>> fetchCategories() async {
    final response = await _api.get('/categories');
    return _list<AdminCategory>(response['data'], AdminCategory.fromJson);
  }

  Future<AdminCategory> createCategory({
    required String namaKategori,
    int? bidangId,
    int? defaultTimId,
  }) async {
    final response = await _api.post(
      '/categories',
      data: {
        'nama_kategori': namaKategori,
        'bidang_id': bidangId,
        'default_tim_id': defaultTimId,
      },
    );
    return AdminCategory.fromJson(response['data'] as Map<String, dynamic>?);
  }

  Future<AdminCategory> updateCategory(
    int id, {
    required String namaKategori,
    int? bidangId,
    int? defaultTimId,
    bool? statusAktif,
  }) async {
    final response = await _api.put(
      '/categories/$id',
      data: {
        'nama_kategori': namaKategori,
        'bidang_id': bidangId,
        'default_tim_id': defaultTimId,
        if (statusAktif != null) 'status_aktif': statusAktif,
      },
    );
    return AdminCategory.fromJson(response['data'] as Map<String, dynamic>?);
  }

  Future<void> deleteCategory(int id) async {
    await _api.delete('/categories/$id');
  }

  Future<List<AdminChatbotMessage>> fetchChatbotMessages() async {
    final response = await _api.get('/chatbot-messages');
    return _list<AdminChatbotMessage>(
      response['data'],
      AdminChatbotMessage.fromJson,
    );
  }

  Future<AdminChatbotMessage> createChatbotMessage({
    required String key,
    required String label,
    required String body,
  }) async {
    final response = await _api.post(
      '/chatbot-messages',
      data: {'key': key, 'label': label, 'body': body},
    );
    return AdminChatbotMessage.fromJson(
      response['data'] as Map<String, dynamic>?,
    );
  }

  Future<AdminChatbotMessage> updateChatbotMessage(
    int id, {
    String? label,
    String? body,
    bool? isActive,
  }) async {
    final response = await _api.put(
      '/chatbot-messages/$id',
      data: {'label': ?label, 'body': ?body, 'is_active': ?isActive},
    );
    return AdminChatbotMessage.fromJson(
      response['data'] as Map<String, dynamic>?,
    );
  }

  Future<void> deleteChatbotMessage(int id) async {
    await _api.delete('/chatbot-messages/$id');
  }

  Future<AdminChatbotSettings> fetchChatbotSettings() async {
    final response = await _api.get('/chatbot-settings');
    return AdminChatbotSettings.fromJson(
      response['data'] as Map<String, dynamic>?,
    );
  }

  Future<AdminChatbotSettings> updateChatbotSettings({
    required String officeStart,
    required String officeEnd,
  }) async {
    final response = await _api.put(
      '/chatbot-settings',
      data: {'office_start': officeStart, 'office_end': officeEnd},
    );
    return AdminChatbotSettings.fromJson(
      response['data'] as Map<String, dynamic>?,
    );
  }

  List<T> _list<T>(Object? data, T Function(Map<String, dynamic>?) fromJson) {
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
}
