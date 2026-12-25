import 'strings_en.dart';
import 'strings_ko.dart';
import 'strings_zh.dart';
import 'strings_ru.dart';
import 'strings_es.dart';
import 'strings_ja.dart';

enum AppLocale {
  en,
  ko,
  zh,
  ru,
  es,
  ja;

  String get code => name;
}

class AppStrings {
  AppStrings._();

  static Map<String, String> _current = enStrings;

  static void setLocale(AppLocale locale) {
    _current = switch (locale) {
      AppLocale.ko => koStrings,
      AppLocale.en => enStrings,
      AppLocale.zh => zhStrings,
      AppLocale.ru => ruStrings,
      AppLocale.es => esStrings,
      AppLocale.ja => jaStrings,
    };
  }

  static String get(String key) => _current[key] ?? enStrings[key] ?? key;
}

/// Shorthand for AppStrings.get
String tr(String key) => AppStrings.get(key);

/// Replace placeholders like {name}, {count}
String trArgs(String key, Map<String, String> args) {
  var result = AppStrings.get(key);
  for (final entry in args.entries) {
    result = result.replaceAll('{${entry.key}}', entry.value);
  }
  return result;
}
