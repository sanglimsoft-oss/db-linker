import 'dart:io';

import 'package:dblinker/services/saved_filter_service.dart';
import 'package:dblinker/services/supabase_query_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  test('presets are kept per table and replaced by name', () async {
    final dir = await Directory.systemTemp.createTemp('saved_filters');
    Hive.init(dir.path);
    final box = await Hive.openBox(SavedFilterService.boxName);
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    final service = SavedFilterService(box);
    const preset = SavedFilter(
      name: 'active',
      orderBy: 'id',
      ascending: false,
      filters: [QueryFilter(column: 'active', operator: 'eq', value: 'true')],
    );
    await service.save('c1', 'users', preset);
    await service.save('c1', 'users', preset);

    final loaded = service.list('c1', 'users').single;
    expect(loaded.orderBy, 'id');
    expect(loaded.ascending, isFalse);
    expect(loaded.filters.single.value, 'true');
    expect(service.list('c1', 'orders'), isEmpty);

    await service.deleteConnection('c1');
    expect(service.list('c1', 'users'), isEmpty);
  });
}
