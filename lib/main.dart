import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/db_connection.dart';
import 'services/saved_filter_service.dart';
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

  await runZonedGuarded(
    () async {
      // Initialize Hive
      await Hive.initFlutter();
      Hive.registerAdapter(DbTypeAdapter());
      Hive.registerAdapter(DbConnectionAdapter());

      // Open settings box for onboarding flag
      final settingsBox = await Hive.openBox('settings');
      final onboardingDone =
          settingsBox.get('onboarding_complete', defaultValue: false) as bool;

      final secureStorage = SecureStorageService();
      ConnectionRepository repository;
      try {
        // Shell history can hold query values, so encrypt it too.
        await _openEncrypted('shell_history', secureStorage, settingsBox);
        await _openEncrypted(
          SavedFilterService.boxName,
          secureStorage,
          settingsBox,
        );
        // The AI chat was removed; drop what older versions stored for it.
        await Hive.deleteBoxFromDisk('chat_history');
        await secureStorage.deleteApiKey('llm_api_key');
        await secureStorage.deleteApiKey('anthropic_api_key');
        repository = await ConnectionRepository.create(secureStorage);
      } catch (e) {
        // Never delete the saved connections on a read error.
        debugPrint('Failed to open local storage: ${e.runtimeType}');
        runApp(const _StorageErrorApp());
        return;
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
    },
    (error, stack) {
      debugPrint('Uncaught error: $error\n$stack');
    },
  );
}

/// Opens [name] encrypted, moving plaintext entries from older versions once.
Future<void> _openEncrypted(
  String name,
  SecureStorageService secureStorage,
  Box settings,
) async {
  final cipher = HiveAesCipher(await secureStorage.getHiveEncryptionKey());
  final flag = 'encrypted_$name';
  final old = <dynamic, dynamic>{};
  if (settings.get(flag) != true && await Hive.boxExists(name)) {
    final plain = await Hive.openBox(name);
    old.addAll(plain.toMap());
    await plain.deleteFromDisk();
  }
  final box = await Hive.openBox(name, encryptionCipher: cipher);
  if (old.isNotEmpty) await box.putAll(old);
  await settings.put(flag, true);
}

class _StorageErrorApp extends StatelessWidget {
  const _StorageErrorApp();

  @override
  Widget build(BuildContext context) => const MaterialApp(
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Could not read local storage. Restart the app. '
            'If this keeps happening, contact support@sanglimsoft.com.',
          ),
        ),
      ),
    ),
  );
}
