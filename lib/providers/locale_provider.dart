import 'dart:ui' as ui;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../core/l10n/app_strings.dart';

final localeProvider = StateNotifierProvider<LocaleNotifier, AppLocale>((ref) {
  final box = Hive.box('settings');
  final saved = box.get('locale') as String?;
  final AppLocale locale;
  if (saved != null) {
    locale = AppLocale.values.firstWhere(
      (l) => l.code == saved,
      orElse: () => AppLocale.en,
    );
  } else {
    final deviceLang = ui.PlatformDispatcher.instance.locale.languageCode;
    locale = AppLocale.values.firstWhere(
      (l) => l.code == deviceLang,
      orElse: () => AppLocale.en,
    );
  }
  return LocaleNotifier(locale);
});

class LocaleNotifier extends StateNotifier<AppLocale> {
  LocaleNotifier(super.initial) {
    AppStrings.setLocale(state);
  }

  void setLocale(AppLocale locale) {
    AppStrings.setLocale(locale);
    Hive.box('settings').put('locale', locale.code);
    state = locale;
  }
}
