import 'package:flutter/services.dart';

/// Where a saved file ended up.
class StoredFile {
  const StoredFile({required this.uri, required this.displayName, required this.sizeBytes});

  final String uri;
  final String displayName;
  final int sizeBytes;
}

class MediaStoreException implements Exception {
  MediaStoreException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Writes files into the public Downloads collection through Android's
/// MediaStore (scoped storage). The native side lives in MediaStoreBridge.kt.
class MediaStoreService {
  MediaStoreService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'remoteward/media_store';
  final MethodChannel _channel;

  Future<StoredFile> saveFile({
    required String sourcePath,
    required String displayName,
    required String mimeType,
  }) async {
    final Map<String, dynamic>? result = await _channel.invokeMapMethod<String, dynamic>(
      'saveToDownloads',
      <String, Object?>{
        'path': sourcePath,
        'displayName': displayName,
        'mimeType': mimeType,
      },
    );
    return _toStored(result, displayName);
  }

  Future<StoredFile> saveText({
    required String displayName,
    required String mimeType,
    required String contents,
  }) async {
    final Map<String, dynamic>? result = await _channel.invokeMapMethod<String, dynamic>(
      'saveTextToDownloads',
      <String, Object?>{
        'displayName': displayName,
        'mimeType': mimeType,
        'contents': contents,
      },
    );
    return _toStored(result, displayName);
  }

  StoredFile _toStored(Map<String, dynamic>? result, String fallbackName) {
    final Object? uri = result?['uri'];
    if (result == null || uri is! String || uri.isEmpty) {
      throw MediaStoreException('Could not save $fallbackName to Downloads.');
    }
    return StoredFile(
      uri: uri,
      displayName: (result['displayName'] as String?) ?? fallbackName,
      sizeBytes: (result['sizeBytes'] as num?)?.toInt() ?? 0,
    );
  }
}
