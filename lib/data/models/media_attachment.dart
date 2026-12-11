import 'package:equatable/equatable.dart';

/// A media file that has been copied into the device Downloads folder and is
/// referenced by its content URI (MediaStore) or file URI on older Android.
class MediaAttachment extends Equatable {
  const MediaAttachment({
    this.id,
    this.feedbackId,
    required this.displayName,
    required this.mimeType,
    required this.uri,
    required this.sizeBytes,
  });

  final int? id;
  final int? feedbackId;
  final String displayName;
  final String mimeType;
  final String uri;
  final int sizeBytes;

  bool get isVideo => mimeType.startsWith('video/');

  Map<String, Object?> toRow(int feedbackId) => <String, Object?>{
        'feedback_id': feedbackId,
        'display_name': displayName,
        'mime_type': mimeType,
        'uri': uri,
        'size_bytes': sizeBytes,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      };

  factory MediaAttachment.fromRow(Map<String, Object?> row) => MediaAttachment(
        id: row['id'] as int?,
        feedbackId: row['feedback_id'] as int?,
        displayName: row['display_name'] as String? ?? '',
        mimeType: row['mime_type'] as String? ?? 'application/octet-stream',
        uri: row['uri'] as String? ?? '',
        sizeBytes: (row['size_bytes'] as num?)?.toInt() ?? 0,
      );

  @override
  List<Object?> get props => <Object?>[id, feedbackId, displayName, mimeType, uri, sizeBytes];
}
