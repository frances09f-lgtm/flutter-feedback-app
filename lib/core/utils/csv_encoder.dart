/// Minimal RFC 4180 CSV writer: quotes any field that contains a comma, a
/// quote or a line break, and doubles embedded quotes.
class CsvEncoder {
  const CsvEncoder._();

  static const String lineBreak = '\r\n';

  static String encode(List<List<String>> rows) {
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < rows.length; i++) {
      buffer.write(rows[i].map(_field).join(','));
      if (i != rows.length - 1) {
        buffer.write(lineBreak);
      }
    }
    return buffer.toString();
  }

  static String _field(String value) {
    final String escaped = value.replaceAll('"', '""');
    final bool needsQuotes = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    return needsQuotes ? '"$escaped"' : escaped;
  }
}
