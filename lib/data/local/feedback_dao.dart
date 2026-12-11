import 'package:sqflite/sqflite.dart';

import '../models/feedback_entry.dart';
import '../models/media_attachment.dart';
import 'app_database.dart';

/// All SQL for feedback lives here so the blocs never touch sqflite directly.
class FeedbackDao {
  FeedbackDao(this._database);

  final AppDatabase _database;

  Future<int> insert(FeedbackEntry entry) async {
    final Database db = await _database.database;
    return db.transaction<int>((Transaction txn) async {
      final int feedbackId = await txn.insert('feedback', entry.toRow());
      for (final MediaAttachment media in entry.media) {
        await txn.insert('media', media.toRow(feedbackId));
      }
      return feedbackId;
    });
  }

  Future<List<FeedbackEntry>> all() async {
    final Database db = await _database.database;
    final List<Map<String, Object?>> rows =
        await db.query('feedback', orderBy: 'created_at DESC, id DESC');
    if (rows.isEmpty) return const <FeedbackEntry>[];

    final List<Map<String, Object?>> mediaRows =
        await db.query('media', orderBy: 'id ASC');
    final Map<int, List<MediaAttachment>> grouped = <int, List<MediaAttachment>>{};
    for (final Map<String, Object?> row in mediaRows) {
      final MediaAttachment media = MediaAttachment.fromRow(row);
      final int key = (row['feedback_id'] as num?)?.toInt() ?? -1;
      grouped.putIfAbsent(key, () => <MediaAttachment>[]).add(media);
    }

    return rows
        .map((Map<String, Object?> row) => FeedbackEntry.fromRow(
              row,
              media: grouped[(row['id'] as num?)?.toInt() ?? -1] ?? const <MediaAttachment>[],
            ))
        .toList();
  }

  Future<int> count() async {
    final Database db = await _database.database;
    final List<Map<String, Object?>> result =
        await db.rawQuery('SELECT COUNT(*) AS total FROM feedback');
    return (result.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<void> delete(int id) async {
    final Database db = await _database.database;
    await db.delete('feedback', where: 'id = ?', whereArgs: <Object?>[id]);
  }
}
