import 'package:flutter_test/flutter_test.dart';
import 'package:dblinker/core/utils/debouncer.dart';

void main() {
  group('Debouncer', () {
    test('calls action after delay', () async {
      final debouncer = Debouncer(delay: const Duration(milliseconds: 50));
      var called = false;

      debouncer.call(() => called = true);

      expect(called, false);
      await Future.delayed(const Duration(milliseconds: 70));
      expect(called, true);

      debouncer.dispose();
    });

    test('cancels previous call when called again', () async {
      final debouncer = Debouncer(delay: const Duration(milliseconds: 50));
      var callCount = 0;

      debouncer.call(() => callCount++);
      await Future.delayed(const Duration(milliseconds: 20));
      debouncer.call(() => callCount++);

      await Future.delayed(const Duration(milliseconds: 70));
      expect(callCount, 1);

      debouncer.dispose();
    });

    test('dispose cancels pending call', () async {
      final debouncer = Debouncer(delay: const Duration(milliseconds: 50));
      var called = false;

      debouncer.call(() => called = true);
      debouncer.dispose();

      await Future.delayed(const Duration(milliseconds: 70));
      expect(called, false);
    });
  });
}
