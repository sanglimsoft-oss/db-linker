import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/constants/app_constants.dart';
import 'core/l10n/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'main.dart';
import 'providers/locale_provider.dart';
import 'providers/theme_provider.dart';
import 'router/app_router.dart';
import 'screens/onboarding/onboarding_screen.dart';

class DbLinkerApp extends ConsumerWidget {
  const DbLinkerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The language chosen in the app also drives the system texts.
    final locale = Locale(ref.watch(localeProvider).name);
    final supported = [for (final l in AppLocale.values) Locale(l.name)];
    final themeMode = ref.watch(themeProvider);
    final onboardingDone = ref.watch(onboardingCompleteProvider);
    final termsAccepted =
        Hive.box('settings').get('terms_accepted', defaultValue: false) as bool;

    if (!onboardingDone) {
      return MaterialApp(
        builder: (context, child) => GestureDetector(
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: child,
        ),
        title: AppConstants.appName,
        locale: locale,
        supportedLocales: supported,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: OnboardingScreen(
          showTerms: !termsAccepted,
          onComplete: () {
            Hive.box('settings').put('onboarding_complete', true);
            if (!termsAccepted) {
              Hive.box('settings').put('terms_accepted', true);
              Hive.box('settings')
                  .put('terms_accepted_at', DateTime.now().toIso8601String());
            }
            ref.read(onboardingCompleteProvider.notifier).state = true;
          },
        ),
      );
    }

    return MaterialApp.router(
      builder: (context, child) => GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: child,
      ),
      title: AppConstants.appName,
      locale: locale,
      supportedLocales: supported,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: appRouter,
    );
  }
}
