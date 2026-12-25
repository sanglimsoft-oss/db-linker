import 'dart:convert';
import 'package:flutter/services.dart';

/// Converts table data to CSV, JSON, or Markdown format.
class CsvExporter {
  CsvExporter._();

  // ─── CSV ───

  /// Converts a list of maps to a CSV string.
  static String toCsv(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) return '';

    final columns = rows.first.keys.toList();
    final buffer = StringBuffer();

    buffer.writeln(columns.map(_escapeCsvField).join(','));
    for (final row in rows) {
      buffer.writeln(
        columns
            .map((col) => _escapeCsvField(row[col]?.toString() ?? ''))
            .join(','),
      );
    }

    return buffer.toString();
  }

  static Future<void> copyToClipboard(List<Map<String, dynamic>> rows) async {
    await Clipboard.setData(ClipboardData(text: toCsv(rows)));
  }

  // ─── JSON ───

  /// Converts a list of maps to a pretty-printed JSON string.
  static String toJson(List<Map<String, dynamic>> rows) =>
      const JsonEncoder.withIndent('  ').convert(rows);

  static Future<void> copyAsJson(List<Map<String, dynamic>> rows) async {
    await Clipboard.setData(ClipboardData(text: toJson(rows)));
  }

  // ─── Markdown ───

  /// Converts a list of maps to a Markdown table string.
  static String toMarkdown(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) return '';

    final columns = rows.first.keys.toList();
    final buffer = StringBuffer();

    // Header
    buffer.writeln('| ${columns.join(' | ')} |');
    // Separator
    buffer.writeln('| ${columns.map((_) => '---').join(' | ')} |');
    // Rows
    for (final row in rows) {
      final cells = columns
          .map((col) => _escapeMarkdown(row[col]?.toString() ?? ''))
          .join(' | ');
      buffer.writeln('| $cells |');
    }

    return buffer.toString();
  }

  static Future<void> copyAsMarkdown(List<Map<String, dynamic>> rows) async {
    await Clipboard.setData(ClipboardData(text: toMarkdown(rows)));
  }

  // ─── Helpers ───

  static String _escapeCsvField(String field) {
    if (field.contains(',') || field.contains('"') || field.contains('\n')) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }

  static String _escapeMarkdown(String value) {
    // Escape pipe characters and collapse newlines
    return value
        .replaceAll('|', '\\|')
        .replaceAll('\n', ' ')
        .replaceAll('\r', '');
  }
}
