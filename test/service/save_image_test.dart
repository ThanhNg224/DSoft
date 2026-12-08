import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spa_project/service/service_save_image.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.dsoft/save_image');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const fixtureUrl = 'https://example.invalid/synthetic-qr.png';
  final fixtureBytes = Uint8List.fromList([137, 80, 78, 71]);
  late List<MethodCall> calls;
  late bool legacy;
  late bool? nativeResult;
  late bool invalidImage;
  late int downloadCount;
  late int permissionCount;
  late ServiceSaveImage service;

  setUp(() {
    calls = [];
    legacy = false;
    nativeResult = true;
    invalidImage = false;
    downloadCount = 0;
    permissionCount = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'requiresLegacyPermission') return legacy;
      if (invalidImage) {
        throw PlatformException(code: 'INVALID_IMAGE');
      }
      return nativeResult;
    });
    service = ServiceSaveImage(
      isAndroid: true,
      download: (uri) async {
        downloadCount++;
        expect(uri, Uri.parse(fixtureUrl));
        return fixtureBytes;
      },
      requestLegacyWrite: () async {
        permissionCount++;
        return false;
      },
    );
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('modern Android downloads and publishes without storage prompt', () async {
    final result = await service.saveImageGallery(fixtureUrl);
    expect(result.isSuccess, isTrue);
    expect(permissionCount, 0);
    expect(downloadCount, 1);
    expect(calls.map((call) => call.method), [
      'requiresLegacyPermission',
      'saveToGallery',
    ]);
    expect(calls.last.arguments, fixtureBytes);
  });

  test('legacy denial never downloads or writes an image', () async {
    legacy = true;
    final result = await service.saveImageGallery(fixtureUrl);
    expect(result.notPermission, isTrue);
    expect(result.isSuccess, isFalse);
    expect(downloadCount, 0);
    expect(permissionCount, 1);
    expect(calls.map((call) => call.method), ['requiresLegacyPermission']);
  });

  test('missing publish confirmation and invalid image both fail', () async {
    nativeResult = null;
    expect((await service.saveImageGallery(fixtureUrl)).isSuccess, isFalse);
    invalidImage = true;
    final invalid = await service.saveImageGallery(fixtureUrl);
    expect(invalid.isSuccess, isFalse);
    expect(invalid.message, 'Tệp tải về không phải ảnh hợp lệ.');
  });

  test('invalid URL does not call the platform or download anything', () async {
    expect((await service.saveImageGallery('file:///temp.png')).isSuccess, isFalse);
    expect(calls, isEmpty);
    expect(downloadCount, 0);
  });

  test('download failure stays local and never calls the gallery writer', () async {
    final failingService = ServiceSaveImage(
      isAndroid: true,
      download: (_) async => throw const FormatException(),
    );
    final result = await failingService.saveImageGallery(fixtureUrl);
    expect(result.isSuccess, isFalse);
    expect(calls.map((call) => call.method), ['requiresLegacyPermission']);
  });
}
