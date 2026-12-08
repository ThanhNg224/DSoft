import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class ServiceSaveImage {
  ServiceSaveImage({
    Future<Uint8List> Function(Uri)? download,
    Future<bool> Function()? requestLegacyWrite,
    bool? isAndroid,
  })  : _download = download ?? _downloadImage,
        _requestLegacyWrite = requestLegacyWrite ?? _requestStorage,
        _isAndroid = isAndroid ?? Platform.isAndroid;

  static const _platform = MethodChannel('com.dsoft/save_image');
  static const _maxBytes = 8 * 1024 * 1024;
  final Future<Uint8List> Function(Uri) _download;
  final Future<bool> Function() _requestLegacyWrite;
  final bool _isAndroid;

  Future<ResultSaveImage> saveImageGallery(String? imageUrl) async {
    final uri = Uri.tryParse(imageUrl?.trim() ?? '');
    if (uri == null ||
        !const ['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return ResultSaveImage.error('URL ảnh không hợp lệ.');
    }
    if (!_isAndroid) {
      return ResultSaveImage.error('Chưa hỗ trợ lưu ảnh trên thiết bị này.');
    }
    try {
      final legacy =
          await _platform.invokeMethod<bool>('requiresLegacyPermission');
      if (legacy == null) {
        return ResultSaveImage.error('Không thể kiểm tra bộ nhớ thiết bị.');
      }
      if (legacy && !await _requestLegacyWrite()) {
        return ResultSaveImage.notPermission(
          'Không có quyền ghi bộ nhớ, vui lòng cấp quyền.',
        );
      }
    } on Exception {
      return ResultSaveImage.error('Không thể kiểm tra bộ nhớ thiết bị.');
    }

    final Uint8List bytes;
    try {
      bytes = await _download(uri);
      if (bytes.isEmpty || bytes.length > _maxBytes) {
        return ResultSaveImage.error('Ảnh rỗng hoặc vượt quá 8 MB.');
      }
    } on Exception {
      return ResultSaveImage.error('Không thể tải ảnh. Vui lòng thử lại.');
    }

    try {
      final saved = await _platform.invokeMethod<bool>(
        'saveToGallery',
        bytes,
      );
      return saved == true
          ? ResultSaveImage.success()
          : ResultSaveImage.error('Không thể lưu ảnh. Vui lòng thử lại.');
    } on PlatformException catch (error) {
      if (error.code == 'INVALID_IMAGE') {
        return ResultSaveImage.error('Tệp tải về không phải ảnh hợp lệ.');
      }
      return ResultSaveImage.error('Không thể lưu ảnh. Vui lòng thử lại.');
    } on Exception {
      return ResultSaveImage.error('Không thể lưu ảnh. Vui lòng thử lại.');
    }
  }

  static Future<bool> _requestStorage() async =>
      (await Permission.storage.request()).isGranted;

  static Future<Uint8List> _downloadImage(Uri uri) async {
    final client = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 15),
    ));
    try {
      final response = await client.getUri<ResponseBody>(
        uri,
        options: Options(responseType: ResponseType.stream),
      );
      final body = response.data;
      if (response.statusCode != 200 || body == null) {
        throw const FormatException();
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in body.stream.timeout(const Duration(seconds: 15))) {
        if (chunk.length > _maxBytes - bytes.length) {
          throw const FormatException();
        }
        bytes.add(chunk);
      }
      return bytes.takeBytes();
    } finally {
      client.close(force: true);
    }
  }
}

class ResultSaveImage {
  final bool isSuccess;
  final String? message;
  final bool notPermission;

  const ResultSaveImage._({
    required this.isSuccess,
    this.message,
    this.notPermission = false,
  });

  factory ResultSaveImage.error(String message) =>
      ResultSaveImage._(isSuccess: false, message: message);

  factory ResultSaveImage.notPermission(String message) =>
      ResultSaveImage._(isSuccess: false, message: message, notPermission: true);

  factory ResultSaveImage.success() =>
      const ResultSaveImage._(isSuccess: true, message: 'Ảnh đã được lưu.');
}
