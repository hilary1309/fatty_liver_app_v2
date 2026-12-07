import 'dart:io';

import 'package:dio/dio.dart';

import '../config.dart';
import 'scan_result.dart';

/// Error with a message that can be shown to the user as-is.
class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// All communication with the analysis server.
class ScanRepository {
  ScanRepository({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: AppConfig.apiBaseUrl,
              connectTimeout: const Duration(seconds: 30),
              sendTimeout: const Duration(seconds: 60),
              // A free Render server can take about a minute to wake up.
              receiveTimeout: const Duration(seconds: 90),
            ));

  final Dio _dio;

  Future<ScanResult> analyse(File image) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        image.path,
        filename: image.path.split(Platform.pathSeparator).last,
      ),
    });
    final data = await _request(() => _dio.post('/detection', data: form));
    return ScanResult.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<ScanResult>> fetchAll() async {
    final data = await _request(() => _dio.get('/get_predictions'));
    final items = (data as Map)['predictions'] as List? ?? const [];
    return items
        .map((e) => ScanResult.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> delete(String id) async {
    await _request(() => _dio.delete('/delete_prediction/$id'));
  }

  Future<dynamic> _request(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      return response.data;
    } on DioException catch (e) {
      throw AppException(_messageFor(e));
    } on SocketException {
      throw const AppException('No internet connection. Check your connection and try again.');
    }
  }

  String _messageFor(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'The server took too long to respond. It may be starting up; try again in a minute.';
      case DioExceptionType.connectionError:
        return 'Could not reach the server. Check your internet connection.';
      case DioExceptionType.badResponse:
        final body = e.response?.data;
        if (body is Map && body['detail'] is String) return body['detail'] as String;
        return 'The server returned an error (${e.response?.statusCode}). Please try again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
