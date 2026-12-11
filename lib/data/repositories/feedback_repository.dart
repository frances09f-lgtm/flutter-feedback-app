import '../local/feedback_dao.dart';
import '../models/feedback_draft.dart';
import '../models/feedback_entry.dart';
import '../models/media_attachment.dart';
import '../models/picked_media.dart';
import '../services/media_store_service.dart';

/// Turns a draft plus the picked media into a stored entry: every attachment is
/// first copied into Downloads through MediaStore, then the entry and its media
/// rows are written in a single database transaction.
class FeedbackRepository {
  FeedbackRepository({required this.dao, required this.mediaStore});

  final FeedbackDao dao;
  final MediaStoreService mediaStore;

  Future<int> submit({
    required String ownerEmail,
    required FeedbackDraft draft,
    required List<PickedMedia> media,
  }) async {
    final List<MediaAttachment> attachments = <MediaAttachment>[];
    for (final PickedMedia picked in media) {
      final StoredFile stored = await mediaStore.saveFile(
        sourcePath: picked.path,
        displayName: picked.displayName,
        mimeType: picked.mimeType,
      );
      attachments.add(MediaAttachment(
        displayName: stored.displayName,
        mimeType: picked.mimeType,
        uri: stored.uri,
        sizeBytes: stored.sizeBytes,
      ));
    }

    final FeedbackEntry entry = FeedbackEntry(
      ownerEmail: ownerEmail,
      submitterName: draft.name.trim(),
      submitterEmail: draft.email.trim(),
      submitterContact: draft.contact.trim(),
      description: draft.description.trim(),
      createdAt: DateTime.now(),
      media: attachments,
    );
    return dao.insert(entry);
  }

  Future<List<FeedbackEntry>> history() => dao.all();

  Future<int> count() => dao.count();
}
