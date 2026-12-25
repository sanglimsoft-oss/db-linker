import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/constants/app_constants.dart';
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
    ref.watch(localeProvider);
    final themeMode = ref.watch(themeProvider);
    final onboardingDone = ref.watch(onboardingCompleteProvider);
    final termsAccepted =
        Hive.box('settings').get('terms_accepted', defaultValue: false) as bool;

    if (!onboardingDone) {
      return MaterialApp(
        title: AppConstants.appName,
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
              Hive.box('settings').put(
                  'terms_accepted_at', DateTime.now().toIso8601String());
            }
            ref.read(onboardingCompleteProvider.notifier).state = true;
          },
        ),
      );
    }

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: appRouter,
    );
  }
}
