import 'package:equatable/equatable.dart';

import 'media_attachment.dart';

/// One submitted piece of feedback, with the media saved for it.
class FeedbackEntry extends Equatable {
  const FeedbackEntry({
    this.id,
    required this.ownerEmail,
    required this.submitterName,
    required this.submitterEmail,
    required this.submitterContact,
    required this.description,
    required this.createdAt,
    this.media = const <MediaAttachment>[],
  });

  final int? id;
  final String ownerEmail;
  final String submitterName;
  final String submitterEmail;
  final String submitterContact;
  final String description;
  final DateTime createdAt;
  final List<MediaAttachment> media;

  String get userDetails => '$submitterName <$submitterEmail> ($submitterContact)';

  String get mediaLinks => media.map((MediaAttachment m) => m.uri).join('; ');

  Map<String, Object?> toRow() => <String, Object?>{
        'owner_email': ownerEmail,
        'submitter_name': submitterName,
        'submitter_email': submitterEmail,
        'submitter_contact': submitterContact,
        'description': description,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory FeedbackEntry.fromRow(Map<String, Object?> row, {List<MediaAttachment> media = const <MediaAttachment>[]}) {
    return FeedbackEntry(
      id: row['id'] as int?,
      ownerEmail: row['owner_email'] as String? ?? '',
      submitterName: row['submitter_name'] as String? ?? '',
      submitterEmail: row['submitter_email'] as String? ?? '',
      submitterContact: row['submitter_contact'] as String? ?? '',
      description: row['description'] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch((row['created_at'] as num?)?.toInt() ?? 0),
      media: media,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        ownerEmail,
        submitterName,
        submitterEmail,
        submitterContact,
        description,
        createdAt,
        media,
      ];
}
