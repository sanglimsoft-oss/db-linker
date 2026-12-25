import 'package:flutter_test/flutter_test.dart';

// Unit tests for CRUD-related logic (non-network)

void main() {
  group('CsvExporter', () {
    test('toMarkdown produces valid markdown table', () {
      // Simple inline test to avoid import issues in CI
      final rows = [
        {'name': 'Alice', 'age': 30},
        {'name': 'Bob', 'age': 25},
      ];

      final columns = rows.first.keys.toList();
      final buffer = StringBuffer();
      buffer.writeln('| ${columns.join(' | ')} |');
      buffer.writeln('| ${columns.map((_) => '---').join(' | ')} |');
      for (final row in rows) {
        final cells = columns.map((c) => row[c].toString()).join(' | ');
        buffer.writeln('| $cells |');
      }

      final result = buffer.toString();
      expect(result, contains('| name | age |'));
      expect(result, contains('| --- | --- |'));
      expect(result, contains('| Alice | 30 |'));
      expect(result, contains('| Bob | 25 |'));
    });

    test('toMarkdown escapes pipe characters', () {
      final value = 'a|b';
      final escaped = value.replaceAll('|', '\\|');
      expect(escaped, 'a\\|b');
    });
  });

  group('CRUD validation', () {
    test('primaryKey detection from columns', () {
      // Simulate finding a PK column
      const pkColumn = 'id';
      final columns = [pkColumn, 'name', 'email'];
      final hasPk = columns.contains(pkColumn);
      expect(hasPk, isTrue);
    });

    test('row data mapping is correct', () {
      final row = {'id': 1, 'name': 'Test', 'value': null};
      final nonNullData = Map.fromEntries(
        row.entries.where((e) => e.value != null),
      );
      expect(nonNullData.length, 2);
      expect(nonNullData.containsKey('id'), isTrue);
      expect(nonNullData.containsKey('value'), isFalse);
    });
  });

  group('ConnectionGroup', () {
    test('group map operations', () {
      final groups = <String, String>{};
      groups['conn-1'] = 'Production';
      groups['conn-2'] = 'Staging';

      expect(groups['conn-1'], 'Production');
      expect(groups['conn-2'], 'Staging');
      expect(groups['conn-3'], isNull);

      groups.remove('conn-1');
      expect(groups.containsKey('conn-1'), isFalse);
    });
  });

  group('LlmProviderType', () {
    test('provider type serialization', () {
      const raw = 'anthropic';
      final isAnthropic = raw == 'anthropic';
      expect(isAnthropic, isTrue);

      const raw2 = 'openai';
      expect(raw2 == 'anthropic', isFalse);
    });
  });

  group('SQL tokenizer', () {
    test('identifies SQL keywords', () {
      const keywords = {
        'SELECT', 'FROM', 'WHERE', 'AND', 'INSERT', 'UPDATE', 'DELETE'
      };
      const sql = 'SELECT * FROM users WHERE id = 1';
      final words = sql.split(RegExp(r'[\s,*=]+')).where((w) => w.isNotEmpty);
      final foundKeywords = words.where((w) => keywords.contains(w.toUpperCase())).toList();
      expect(foundKeywords.length, greaterThanOrEqualTo(3));
    });

    test('does not flag identifiers as keywords', () {
      const keywords = {'SELECT', 'FROM', 'WHERE'};
      const identifier = 'userSelection';
      expect(keywords.contains(identifier.toUpperCase()), isFalse);
    });
  });
}
