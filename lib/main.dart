import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/db_connection.dart';
import 'services/secure_storage_service.dart';
import 'services/connection_repository.dart';
import 'providers/connection_provider.dart';
import 'app.dart';

/// Provider to track if onboarding has been completed.
final onboardingCompleteProvider = StateProvider<bool>((ref) => false);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global error handling
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };

  await runZonedGuarded(() async {
    // Initialize Hive
    await Hive.initFlutter();
    Hive.registerAdapter(DbTypeAdapter());
    Hive.registerAdapter(DbConnectionAdapter());

    // Open settings box for onboarding flag
    final settingsBox = await Hive.openBox('settings');
    final onboardingDone =
        settingsBox.get('onboarding_complete', defaultValue: false) as bool;

    // Open additional Hive boxes
    await Hive.openBox('shell_history');
    await Hive.openBox('chat_history');

    // Create repository (now with encrypted Hive box)
    final secureStorage = SecureStorageService();
    ConnectionRepository repository;
    try {
      repository = await ConnectionRepository.create(secureStorage);
    } catch (e) {
      // If encrypted box fails (e.g. key changed), delete and recreate
      debugPrint('Failed to open encrypted box, resetting: $e');
      await Hive.deleteBoxFromDisk('connections');
      repository = await ConnectionRepository.create(secureStorage);
    }

    runApp(
      ProviderScope(
        overrides: [
          connectionRepositoryProvider.overrideWithValue(repository),
          onboardingCompleteProvider.overrideWith((ref) => onboardingDone),
        ],
        child: const DbLinkerApp(),
      ),
    );
  }, (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
  });
}
