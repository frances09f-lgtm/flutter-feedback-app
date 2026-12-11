import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/core/utils/csv_encoder.dart';

void main() {
  group('CsvEncoder', () {
    test('joins fields with commas and rows with CRLF', () {
      final String csv = CsvEncoder.encode(<List<String>>[
        <String>['Device Owner', 'User Details'],
        <String>['owner@example.com', 'Alex Rivera <alex@example.com> (+1 202 555 0143)'],
      ]);
      expect(csv, 'Device Owner,User Details\r\nowner@example.com,Alex Rivera <alex@example.com> (+1 202 555 0143)');
    });

    test('quotes fields containing commas, quotes or line breaks', () {
      final String csv = CsvEncoder.encode(<List<String>>[
        <String>['a,b', 'say "hi"', 'line\nbreak'],
      ]);
      expect(csv, '"a,b","say ""hi""","line\nbreak"');
    });

    test('keeps empty fields empty', () {
      expect(CsvEncoder.encode(<List<String>>[<String>['', 'x']]), ',x');
    });

    test('does not add a trailing line break', () {
      final String csv = CsvEncoder.encode(<List<String>>[
        <String>['one'],
        <String>['two'],
      ]);
      expect(csv.endsWith('two'), isTrue);
    });
  });
}
