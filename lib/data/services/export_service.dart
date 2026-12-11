import 'package:intl/intl.dart';

import '../../core/utils/csv_encoder.dart';
import '../models/feedback_entry.dart';
import 'media_store_service.dart';

class ExportResult {
  const ExportResult({
    required this.fileName,
    required this.uri,
    required this.entryCount,
  });

  final String fileName;
  final String uri;
  final int entryCount;
}

/// Builds the owner CSV and writes it to Downloads.
class ExportService {
  ExportService({required this.mediaStore});

  static const List<String> headers = <String>[
    'Device Owner',
    'User Details',
    'Bug/Issue Description',
    'User Device Media Links',
  ];

  final MediaStoreService mediaStore;

  String buildCsv(List<FeedbackEntry> entries) {
    final List<List<String>> rows = <List<String>>[
      headers,
      for (final FeedbackEntry entry in entries)
        <String>[
          entry.ownerEmail,
          entry.userDetails,
          entry.description,
          entry.mediaLinks,
        ],
    ];
    return CsvEncoder.encode(rows);
  }

  Future<ExportResult> export(List<FeedbackEntry> entries) async {
    final String fileName =
        'feedback_export_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv';
    final StoredFile stored = await mediaStore.saveText(
      displayName: fileName,
      mimeType: 'text/csv',
      contents: buildCsv(entries),
    );
    return ExportResult(fileName: stored.displayName, uri: stored.uri, entryCount: entries.length);
  }
}
