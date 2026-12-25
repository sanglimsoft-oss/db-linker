import 'package:flutter_test/flutter_test.dart';
import 'package:dblinker/services/shell_command_service.dart';

void main() {
  group('ShellResult', () {
    test('constructs with required fields', () {
      final result = ShellResult(
        command: 'help',
        output: 'some output',
        elapsed: const Duration(milliseconds: 10),
      );

      expect(result.command, 'help');
      expect(result.output, 'some output');
      expect(result.isError, false);
      expect(result.tableData, isNull);
      expect(result.elapsed.inMilliseconds, 10);
    });

    test('constructs with error flag', () {
      final result = ShellResult(
        command: 'bad',
        output: 'error msg',
        isError: true,
        elapsed: Duration.zero,
      );

      expect(result.isError, true);
    });

    test('constructs with table data', () {
      final result = ShellResult(
        command: 'SELECT *',
        output: '2 rows',
        tableData: [
          {'id': 1, 'name': 'a'},
          {'id': 2, 'name': 'b'},
        ],
        elapsed: const Duration(milliseconds: 50),
      );

      expect(result.tableData, hasLength(2));
      expect(result.tableData!.first['id'], 1);
    });
  });
}
