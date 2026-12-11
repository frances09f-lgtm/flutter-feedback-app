import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/data/models/feedback_entry.dart';
import 'package:remoteward_feedback/data/models/media_attachment.dart';
import 'package:remoteward_feedback/data/services/export_service.dart';
import 'package:remoteward_feedback/data/services/media_store_service.dart';

class _FakeMediaStore extends MediaStoreService {
  _FakeMediaStore() : super(channel: const MethodChannel('test/none'));

  String? lastContents;
  String? lastDisplayName;

  @override
  Future<StoredFile> saveText({
    required String displayName,
    required String mimeType,
    required String contents,
  }) async {
    lastContents = contents;
    lastDisplayName = displayName;
    return StoredFile(uri: 'content://downloads/$displayName', displayName: displayName, sizeBytes: contents.length);
  }
}

void main() {
  final FeedbackEntry entry = FeedbackEntry(
    ownerEmail: 'owner@example.com',
    submitterName: 'Alex Rivera',
    submitterEmail: 'alex@example.com',
    submitterContact: '+1 202 555 0143',
    description: 'Export closes the app, with a comma inside.',
    createdAt: DateTime(2026, 12, 11, 10, 30),
    media: const <MediaAttachment>[
      MediaAttachment(
        displayName: 'shot.png',
        mimeType: 'image/png',
        uri: 'content://media/external/downloads/1',
        sizeBytes: 10,
      ),
      MediaAttachment(
        displayName: 'clip.mp4',
        mimeType: 'video/mp4',
        uri: 'content://media/external/downloads/2',
        sizeBytes: 20,
      ),
    ],
  );

  test('builds the four required columns in order', () {
    final ExportService service = ExportService(mediaStore: _FakeMediaStore());
    final String csv = service.buildCsv(<FeedbackEntry>[entry]);
    final List<String> lines = csv.split('\r\n');
    expect(lines.first, 'Device Owner,User Details,Bug/Issue Description,User Device Media Links');
    expect(lines[1], contains('owner@example.com'));
    expect(lines[1], contains('Alex Rivera <alex@example.com> (+1 202 555 0143)'));
    expect(lines[1], contains('"Export closes the app, with a comma inside."'));
    expect(
      lines[1],
      contains('content://media/external/downloads/1; content://media/external/downloads/2'),
    );
  });

  test('writes the csv through MediaStore with a timestamped name', () async {
    final _FakeMediaStore store = _FakeMediaStore();
    final ExportService service = ExportService(mediaStore: store);
    final ExportResult result = await service.export(<FeedbackEntry>[entry]);
    expect(store.lastDisplayName, matches(r'^feedback_export_\d{8}_\d{6}\.csv$'));
    expect(store.lastContents, contains('Device Owner'));
    expect(result.entryCount, 1);
    expect(result.uri, startsWith('content://downloads/'));
  });
}
