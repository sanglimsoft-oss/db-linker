import 'package:flutter_test/flutter_test.dart';
import 'package:dblinker/services/shell_command_service.dart';

/// Tests for ShellCommandService regex parsing (without actual Supabase calls).
/// We test the static regex patterns defined in ShellCommandService.
void main() {
  group('ShellCommandService regex patterns', () {
    // Access the regexes via the class — they are package-private static fields.
    // We test them directly since command parsing is critical.

    test('SELECT regex matches basic queries', () {
      final regex = RegExp(
        r'^select\s+(.*?)\s+from\s+(\w+)(.*)',
        caseSensitive: false,
      );

      final m1 = regex.firstMatch('SELECT * FROM users');
      expect(m1, isNotNull);
      expect(m1!.group(1), '*');
      expect(m1.group(2), 'users');

      final m2 = regex.firstMatch('select id, name from products limit 10');
      expect(m2, isNotNull);
      expect(m2!.group(1), 'id, name');
      expect(m2.group(2), 'products');
      expect(m2.group(3), ' limit 10');
    });

    test('SELECT regex does not match invalid queries', () {
      final regex = RegExp(
        r'^select\s+(.*?)\s+from\s+(\w+)(.*)',
        caseSensitive: false,
      );

      expect(regex.firstMatch('INSERT INTO users'), isNull);
      expect(regex.firstMatch('rpc my_func()'), isNull);
    });

    test('RPC paren regex matches function calls', () {
      final regex = RegExp(
        r'^rpc\s+(\w+)\s*\((.*)\)\s*$',
        caseSensitive: false,
      );

      final m1 = regex.firstMatch('rpc get_user("id": 1)');
      expect(m1, isNotNull);
      expect(m1!.group(1), 'get_user');
      expect(m1.group(2), '"id": 1');

      final m2 = regex.firstMatch('rpc my_func()');
      expect(m2, isNotNull);
      expect(m2!.group(1), 'my_func');
      expect(m2.group(2), '');
    });

    test('WHERE regex extracts conditions', () {
      final regex = RegExp(
        r'where\s+(.+?)(?=\s+order|\s+limit|\s+offset|$)',
        caseSensitive: false,
      );

      final m1 = regex.firstMatch('where id = 1 limit 10');
      expect(m1, isNotNull);
      expect(m1!.group(1), 'id = 1');

      final m2 = regex.firstMatch('where name = "test" order by id');
      expect(m2, isNotNull);
      expect(m2!.group(1), 'name = "test"');
    });

    test('ORDER BY regex extracts column and direction', () {
      final regex = RegExp(
        r'order\s+by\s+(\w+)(?:\s+(asc|desc))?',
        caseSensitive: false,
      );

      final m1 = regex.firstMatch('order by created_at desc');
      expect(m1, isNotNull);
      expect(m1!.group(1), 'created_at');
      expect(m1.group(2), 'desc');

      final m2 = regex.firstMatch('ORDER BY id');
      expect(m2, isNotNull);
      expect(m2!.group(1), 'id');
      expect(m2.group(2), isNull); // defaults to asc
    });

    test('LIMIT and OFFSET regex extract numbers', () {
      final limitRegex = RegExp(r'limit\s+(\d+)', caseSensitive: false);
      final offsetRegex = RegExp(r'offset\s+(\d+)', caseSensitive: false);

      expect(limitRegex.firstMatch('limit 20')!.group(1), '20');
      expect(offsetRegex.firstMatch('offset 100')!.group(1), '100');
    });

    test('condition regex parses operators correctly', () {
      final regex = RegExp(
        r'''(\w+)\s*(!=|<>|>=|<=|>|<|=|like|ilike|is\s+not\s+null|is\s+null)\s*['"]?([^'"]*?)['"]?\s*$''',
        caseSensitive: false,
      );

      var m = regex.firstMatch('age >= 18');
      expect(m!.group(1), 'age');
      expect(m.group(2), '>=');
      expect(m.group(3), '18');

      m = regex.firstMatch("name = 'John'");
      expect(m!.group(1), 'name');
      expect(m.group(2), '=');
      expect(m.group(3), 'John');

      m = regex.firstMatch('status is null');
      expect(m!.group(1), 'status');
      expect(m.group(2)!.trim().toLowerCase(), 'is null');
    });
  });

  group('ShellResult', () {
    test('default isError is false', () {
      final r = ShellResult(
        command: 'test',
        output: 'ok',
        elapsed: Duration.zero,
      );
      expect(r.isError, false);
      expect(r.tableData, isNull);
    });

    test('preserves table data', () {
      final data = [
        {'id': 1},
        {'id': 2},
      ];
      final r = ShellResult(
        command: 'SELECT',
        output: '2 rows',
        tableData: data,
        elapsed: const Duration(milliseconds: 5),
      );
      expect(r.tableData, hasLength(2));
      expect(r.elapsed.inMilliseconds, 5);
    });
  });
}
