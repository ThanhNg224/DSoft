import 'dart:async';

import 'package:spa_project/features/session/domain/session.dart';
import 'package:spa_project/base_project/package.dart';

class ServiceNetwork {
  ServiceNetwork({
    required String baseUrl,
    required SessionStore session,
    Dio? client,
  }) : _session = session,
       _dio = client ?? Dio(BaseOptions(baseUrl: baseUrl));

  final SessionStore _session;
  final Dio _dio;

  final Duration _duration = const Duration(seconds: 11);

  Future<Result<T>> _request<T>({
    required String endpoint,
    required String method,
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
    required T Function(dynamic) fromJson,
  }) async {
    try {
      final response = await _dio
          .request(
            endpoint,
            data: data,
            queryParameters: query,
            options: Options(method: method),
          )
          .timeout(_duration);
      return _handleResponse<T>(response, fromJson);
    } on TimeoutException {
      return Failure<T>(Result.isTimeOut);
    } on DioException catch (dioException) {
      if (dioException.type == DioExceptionType.connectionError) {
        return Failure<T>(Result.isNotConnect);
      } else {
        return Failure<T>(Result.isDueServer);
      }
    } catch (_) {
      return Failure<T>(Result.isError);
    }
  }

  Future<Result<T>> get<T>({
    required String endpoint,
    Map<String, dynamic>? query,
    required T Function(dynamic) fromJson,
  }) {
    return _request<T>(
      endpoint: endpoint,
      method: 'GET',
      query: query,
      fromJson: fromJson,
    );
  }

  Future<Result<T>> post<T>({
    required String endpoint,
    Map<String, dynamic>? data,
    required T Function(dynamic) fromJson,
    bool withToken = false,
  }) {
    return _request<T>(
      endpoint: endpoint,
      method: 'POST',
      data: _insertToken(withToken, data),
      fromJson: fromJson,
    );
  }

  Future<Result<T>> put<T>({
    required String endpoint,
    Map<String, dynamic>? data,
    required T Function(dynamic) fromJson,
    bool withToken = false,
  }) {
    return _request<T>(
      endpoint: endpoint,
      method: 'PUT',
      data: _insertToken(withToken, data),
      fromJson: fromJson,
    );
  }

  Future<Result<T>> delete<T>({
    required String endpoint,
    Map<String, dynamic>? query,
    Map<String, dynamic>? data,
    required T Function(dynamic) fromJson,
    bool withToken = false,
  }) {
    return _request<T>(
      endpoint: endpoint,
      method: 'DELETE',
      query: query,
      data: _insertToken(withToken, data),
      fromJson: fromJson,
    );
  }

  Result<T> _handleResponse<T>(
    Response response,
    T Function(dynamic)? fromJson,
  ) {
    if (response.statusCode == 200) {
      if (fromJson == null) return Success<T>(null as T);
      final data = response.data;
      return Success(fromJson(data));
    } else {
      return Failure<T>(Result.isHttp);
    }
  }

  Map<String, dynamic> _insertToken(
    bool withToken,
    Map<String, dynamic>? data,
  ) => {
    ...?data,
    'id_spa': _session.workspaceId,
    if (withToken) MyConfig.tokenStringKey: _session.token,
  };

  Future<Result<T>> postFormData<T>({
    required String endpoint,
    required FormData data,
    required T Function(dynamic) fromJson,
    bool withToken = false,
  }) async {
    try {
      if (withToken) {
        data.fields.add(MapEntry(MyConfig.tokenStringKey, _session.token));
        data.fields.add(MapEntry('id_spa', _session.workspaceId.toString()));
      }

      final response = await _dio
          .post(
            endpoint,
            data: data,
            options: Options(contentType: 'multipart/form-data'),
          )
          .timeout(_duration);

      return _handleResponse<T>(response, fromJson);
    } on TimeoutException {
      return Failure<T>(Result.isTimeOut);
    } on DioException catch (dioException) {
      if (dioException.type == DioExceptionType.connectionError) {
        return Failure<T>(Result.isNotConnect);
      } else {
        return Failure<T>(Result.isDueServer);
      }
    } catch (_) {
      return Failure<T>(Result.isError);
    }
  }
}
