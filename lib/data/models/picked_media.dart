import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:path/path.dart' as p;

/// A file chosen from the gallery that has not been copied to Downloads yet.
class PickedMedia extends Equatable {
  const PickedMedia({
    required this.path,
    required this.displayName,
    required this.mimeType,
    required this.sizeBytes,
  });

  final String path;
  final String displayName;
  final String mimeType;
  final int sizeBytes;

  bool get isVideo => mimeType.startsWith('video/');

  static Future<PickedMedia> fromPath(String path) async {
    final File file = File(path);
    final int size = await file.length();
    final String extension = p.extension(path).replaceFirst('.', '').toLowerCase();
    final String mimeType = _mimeFor(extension);
    final String stamp = DateTime.now().millisecondsSinceEpoch.toString();
    return PickedMedia(
      path: path,
      displayName: 'feedback_${stamp}_${p.basename(path)}',
      mimeType: mimeType,
      sizeBytes: size,
    );
  }

  static String _mimeFor(String extension) {
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      case 'gif':
        return 'image/gif';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case '3gp':
        return 'video/3gpp';
      case 'mkv':
        return 'video/x-matroska';
      default:
        return 'application/octet-stream';
    }
  }

  @override
  List<Object?> get props => <Object?>[path, displayName, mimeType, sizeBytes];
}
