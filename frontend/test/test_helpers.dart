import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_picker_platform_interface/file_picker_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

void setMockSharedPreferences([Map<String, Object> values = const {}]) {
  SharedPreferences.setMockInitialValues(values);
}

class SecureStorageMock {
  SecureStorageMock();

  final Map<String, String> _data = <String, String>{};
  MethodChannel? _channel;

  void install() {
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    _channel = channel;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, _handleCall);
  }

  void clear() => _data.clear();

  void setValue(String key, String value) {
    _data[key] = value;
  }

  Future<dynamic> _handleCall(MethodCall call) async {
    final args = call.arguments is Map ? Map<String, dynamic>.from(call.arguments as Map) : {};
    final key = args['key']?.toString();
    switch (call.method) {
      case 'read':
        if (key == null) return null;
        return _data[key];
      case 'write':
        if (key == null) return null;
        final value = args['value']?.toString() ?? '';
        _data[key] = value;
        return null;
      case 'delete':
        if (key == null) return null;
        _data.remove(key);
        return null;
      case 'readAll':
        return Map<String, String>.from(_data);
      case 'deleteAll':
        _data.clear();
        return null;
      case 'containsKey':
        if (key == null) return false;
        return _data.containsKey(key);
      default:
        return null;
    }
  }

  void dispose() {
    if (_channel == null) return;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel!, null);
  }
}

class TestFilePickerPlatform extends FilePickerPlatform {
  TestFilePickerPlatform({this.result});

  FilePickerResult? result;

  @override
  Future<FilePickerResult?> pickFiles({
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    bool allowCompression = true,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    String? dialogTitle,
    String? initialDirectory,
  }) async {
    return result;
  }
}

class TestImagePickerPlatform extends ImagePickerPlatform {
  TestImagePickerPlatform({this.nextFile});

  XFile? nextFile;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    int? imageQuality,
    double? maxWidth,
    double? maxHeight,
    bool requestFullMetadata = true,
  }) async {
    return nextFile;
  }

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    return nextFile;
  }

  @override
  Future<List<XFile>> pickMultiImage({
    int? imageQuality,
    double? maxWidth,
    double? maxHeight,
    bool requestFullMetadata = true,
  }) async {
    return nextFile == null ? <XFile>[] : <XFile>[nextFile!];
  }

  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async {
    return nextFile == null ? <XFile>[] : <XFile>[nextFile!];
  }

  @override
  Future<XFile?> pickVideo({
    required ImageSource source,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    Duration? maxDuration,
  }) async {
    return null;
  }

  @override
  Future<XFile?> pickMedia({
    required ImageSource source,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    int? imageQuality,
    double? maxWidth,
    double? maxHeight,
    bool requestFullMetadata = true,
  }) async {
    return nextFile;
  }
}

FilePickerResult buildFilePickerResult(
  String name,
  Uint8List bytes, {
  String? path,
}) {
  return FilePickerResult([
    PlatformFile(
      name: name,
      size: bytes.length,
      bytes: bytes,
      path: path,
    ),
  ]);
}

XFile buildXFile(String name, Uint8List bytes) {
  return XFile.fromData(
    bytes,
    name: name,
    mimeType: 'image/png',
    length: bytes.length,
  );
}

void installFilePicker(FilePickerResult? result) {
  FilePicker.platform = TestFilePickerPlatform(result: result);
}

void installImagePicker(XFile? file) {
  ImagePickerPlatform.instance = TestImagePickerPlatform(nextFile: file);
}

class TestHttpOverrides extends HttpOverrides {
  TestHttpOverrides({required this.responseBytes, this.statusCode = 200});

  final Uint8List responseBytes;
  final int statusCode;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _TestHttpClient(responseBytes: responseBytes, statusCode: statusCode);
  }
}

class _TestHttpClient implements HttpClient {
  _TestHttpClient({required this.responseBytes, required this.statusCode});

  final Uint8List responseBytes;
  final int statusCode;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    return _TestHttpClientRequest(responseBytes: responseBytes, statusCode: statusCode);
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestHttpClientRequest implements HttpClientRequest {
  _TestHttpClientRequest({required this.responseBytes, required this.statusCode});

  final Uint8List responseBytes;
  final int statusCode;

  @override
  Future<HttpClientResponse> close() async {
    return _TestHttpClientResponse(responseBytes: responseBytes, statusCode: statusCode);
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _TestHttpClientResponse({required this.responseBytes, required int statusCode})
      : _statusCode = statusCode;

  final Uint8List responseBytes;
  final int _statusCode;

  @override
  int get statusCode => _statusCode;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
      {Function? onError, void Function()? onDone, bool? cancelOnError}) {
    return Stream<List<int>>.fromIterable([responseBytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Uint8List transparentImageBytes() {
  // 1x1 transparent PNG
  const bytes = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x60, 0x00, 0x00, 0x00,
    0x02, 0x00, 0x01, 0xE5, 0x27, 0xD4, 0xA2, 0x00, 0x00, 0x00, 0x00,
    0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ];
  return Uint8List.fromList(bytes);
}
