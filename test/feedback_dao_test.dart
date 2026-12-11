import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/data/local/app_database.dart';
import 'package:remoteward_feedback/data/local/feedback_dao.dart';
import 'package:remoteward_feedback/data/models/feedback_entry.dart';
import 'package:remoteward_feedback/data/models/media_attachment.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase database;
  late FeedbackDao dao;

  setUp(() {
    database = AppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    dao = FeedbackDao(database);
  });

  tearDown(() async {
    await database.close();
  });

  FeedbackEntry sample({String description = 'Tapping export closes the app.'}) {
    return FeedbackEntry(
      ownerEmail: 'owner@example.com',
      submitterName: 'Alex Rivera',
      submitterEmail: 'alex@example.com',
      submitterContact: '+1 202 555 0143',
      description: description,
      createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      media: const <MediaAttachment>[
        MediaAttachment(
          displayName: 'shot.png',
          mimeType: 'image/png',
          uri: 'content://media/external/downloads/1',
          sizeBytes: 2048,
        ),
      ],
    );
  }

  test('stores feedback with its media and reads it back', () async {
    final int id = await dao.insert(sample());
    expect(id, greaterThan(0));

    final List<FeedbackEntry> entries = await dao.all();
    expect(entries, hasLength(1));
    expect(entries.single.submitterName, 'Alex Rivera');
    expect(entries.single.media, hasLength(1));
    expect(entries.single.media.single.uri, 'content://media/external/downloads/1');
    expect(entries.single.userDetails, 'Alex Rivera <alex@example.com> (+1 202 555 0143)');
  });

  test('returns newest first', () async {
    await dao.insert(sample(description: 'Older report about the chart.'));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await dao.insert(sample(description: 'Newer report about the export.'));
    final List<FeedbackEntry> entries = await dao.all();
    expect(entries.first.description, contains('Newer'));
  });

  test('counts entries and cascades media deletes', () async {
    final int id = await dao.insert(sample());
    expect(await dao.count(), 1);
    await dao.delete(id);
    expect(await dao.count(), 0);
    final List<FeedbackEntry> entries = await dao.all();
    expect(entries, isEmpty);
  });
}
