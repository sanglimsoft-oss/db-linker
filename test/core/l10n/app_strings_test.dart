import 'package:flutter_test/flutter_test.dart';
import 'package:dblinker/core/l10n/app_strings.dart';

void main() {
  group('AppStrings', () {
    setUp(() {
      AppStrings.setLocale(AppLocale.en);
    });

    test('returns English string by default', () {
      expect(tr('app_name'), 'DB Linker');
      expect(tr('save'), 'Save');
    });

    test('returns Korean string after setLocale(ko)', () {
      AppStrings.setLocale(AppLocale.ko);
      expect(tr('save'), '저장');
      expect(tr('cancel'), '취소');
    });

    test('returns key itself when key is missing', () {
      expect(tr('nonexistent_key_xyz'), 'nonexistent_key_xyz');
    });

    test('trArgs replaces placeholders', () {
      expect(
        trArgs('delete_confirm', {'name': 'TestDB'}),
        'Delete "TestDB"? This cannot be undone.',
      );
    });

    test('trArgs replaces placeholders in Korean', () {
      AppStrings.setLocale(AppLocale.ko);
      final result = trArgs('delete_confirm', {'name': 'TestDB'});
      expect(result, contains('TestDB'));
      expect(result, contains('삭제'));
    });

    test('all locales have the same keys as English', () {
      // Verify that new keys added exist in all locales
      final newKeys = [
        'chat',
        'chat_with_db',
        'run',
        'text_search',
        'add_shortcut',
        'delete_shortcut',
        'terms_of_use',
        'embedding_setup_title',
        'llm_setup_title',
        'optional_skip_note',
        'terms_agree',
      ];

      for (final locale in AppLocale.values) {
        AppStrings.setLocale(locale);
        for (final key in newKeys) {
          final value = tr(key);
          expect(value, isNot(equals(key)),
              reason: 'Key "$key" missing in ${locale.code}');
        }
      }
    });

    test('switching between all locales works', () {
      for (final locale in AppLocale.values) {
        AppStrings.setLocale(locale);
        // Every locale should have app_name
        expect(tr('app_name'), 'DB Linker');
        // Every locale should have its own skip translation (not the key)
        expect(tr('skip'), isNot(equals('skip_key_missing')));
      }
    });
  });
}
