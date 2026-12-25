// Walks through the main screens with made-up connections. To save them for the
// README:
// SHOTS=1 flutter test test/readme
import 'dart:io';

import 'package:dblinker/app.dart';
import 'package:dblinker/main.dart';
import 'package:dblinker/models/db_connection.dart';
import 'package:dblinker/providers/connection_provider.dart';
import 'package:dblinker/router/app_router.dart';
import 'package:dblinker/services/connection_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'shot.dart';

/// Made-up connections on a reserved example domain. Nothing is contacted.
class _Repository implements ConnectionRepository {
  final connections = [
    DbConnection(
      id: 'shop',
      name: 'Bakery orders',
      dbType: DbType.supabase,
      hostUrl: 'https://bakery.example.com',
      createdAt: DateTime(2026, 12, 19),
    ),
    DbConnection(
      id: 'club',
      name: 'Reading club',
      dbType: DbType.supabase,
      hostUrl: 'https://db.example.com',
      createdAt: DateTime(2026, 12, 12),
    ),
    DbConnection(
      id: 'recipes',
      name: 'Recipe search',
      dbType: DbType.pinecone,
      hostUrl: 'https://vectors.example.com',
      createdAt: DateTime(2026, 12, 5),
    ),
  ];

  @override
  List<DbConnection> getAll() => connections;

  @override
  DbConnection? getById(String id) =>
      connections.where((c) => c.id == id).firstOrNull;

  @override
  Future<String?> getApiKey(String connectionId) async => 'example-key';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() async {
    await loadShotFonts();
    // The test fonts have no monospace face. Name one with SHOT_MONO_FONT, or
    // Roboto stands in for it.
    final mono = File(
      Platform.environment['SHOT_MONO_FONT'] ??
          '${Platform.environment['FLUTTER_ROOT']}'
              '/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    ).readAsBytesSync();
    final loader = FontLoader('monospace')
      ..addFont(Future.value(ByteData.sublistView(mono)));
    await loader.load();
    // Kept in memory only.
    await Hive.openBox('settings', bytes: Uint8List(0));
    await Hive.openBox('shell_history', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);

  testWidgets('screenshots', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectionRepositoryProvider.overrideWithValue(_Repository()),
          onboardingCompleteProvider.overrideWith((ref) => true),
        ],
        child: const DbLinkerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await saveShot(tester, 'home');

    appRouter.go('/connections/shop');
    await tester.pumpAndSettle();
    await saveShot(tester, 'detail');

    appRouter.go('/connections/shop/shell');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, r'\conninfo');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await saveShot(tester, 'shell');
  });
}
