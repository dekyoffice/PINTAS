import 'package:dio/dio.dart';

import 'api_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    void Function()? onUnauthorized,
  }) : _tokenStorage = tokenStorage,
       _dio = Dio(
         BaseOptions(
           baseUrl: ApiConfig.baseUrl,
           connectTimeout: ApiConfig.connectTimeout,
           receiveTimeout: ApiConfig.receiveTimeout,
           headers: {'Accept': 'application/json'},
         ),
       ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401) {
            _tokenStorage.clear();
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;
  final TokenStorage _tokenStorage;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return _request(() => _dio.get(path, queryParameters: queryParameters));
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    return _request(
      () => _dio.post(path, data: data, queryParameters: queryParameters),
    );
  }

  Future<Map<String, dynamic>> put(String path, {Object? data}) async {
    return _request(() => _dio.put(path, data: data));
  }

  Future<Map<String, dynamic>> delete(String path) async {
    return _request(() => _dio.delete(path));
  }

  Future<List<int>> getBytes(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        queryParameters: queryParameters,
        options: Options(responseType: ResponseType.bytes),
      );
      return response.data ?? [];
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    MultipartFile? file,
    Map<String, dynamic>? fields,
    void Function(int, int)? onSendProgress,
  }) async {
    final form = FormData();
    if (file != null) {
      form.files.add(MapEntry('file', file));
    }
    fields?.forEach((key, value) {
      form.fields.add(MapEntry(key, value?.toString() ?? ''));
    });
    return _request(
      () => _dio.post(path, data: form, onSendProgress: onSendProgress),
    );
  }

  Future<Map<String, dynamic>> _request(
    Future<Response<dynamic>> Function() fn,
  ) async {
    try {
      final response = await fn();
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return data;
      }
      return {'success': true, 'message': 'OK', 'data': data};
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
