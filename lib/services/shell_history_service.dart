import 'package:hive_flutter/hive_flutter.dart';

/// Persists shell command history in Hive.
class ShellHistoryService {
  static const _boxName = 'shell_history';
  static const _key = 'history';
  static const _maxItems = 500;

  static Future<Box> _box() async {
    if (Hive.isBoxOpen(_boxName)) return Hive.box(_boxName);
    return Hive.openBox(_boxName);
  }

  /// Loads persisted history (oldest → newest).
  static Future<List<String>> load() async {
    final box = await _box();
    final raw = box.get(_key);
    if (raw == null) return [];
    return List<String>.from(raw as List);
  }

  /// Saves the history list.
  static Future<void> save(List<String> history) async {
    final box = await _box();
    final trimmed = history.length > _maxItems
        ? history.sublist(history.length - _maxItems)
        : history;
    await box.put(_key, trimmed);
  }

  /// Appends a single command and saves.
  static Future<void> append(String command) async {
    final history = await load();
    // Avoid duplicating the last entry
    if (history.isNotEmpty && history.last == command) return;
    history.add(command);
    await save(history);
  }

  /// Clears all history.
  static Future<void> clear() async {
    final box = await _box();
    await box.delete(_key);
  }
}
