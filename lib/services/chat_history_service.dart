import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';

class PersistedChatMessage {
  final String role; // 'user', 'assistant', 'result'
  final String content;
  final List<Map<String, dynamic>>? tableData;

  const PersistedChatMessage({
    required this.role,
    required this.content,
    this.tableData,
  });

  Map<String, dynamic> toJson() => {
        'role': role,
        'content': content,
        if (tableData != null) 'tableData': tableData,
      };

  factory PersistedChatMessage.fromJson(Map<String, dynamic> json) {
    final rawTable = json['tableData'];
    return PersistedChatMessage(
      role: json['role'] as String,
      content: json['content'] as String,
      tableData: rawTable != null
          ? List<Map<String, dynamic>>.from(
              (rawTable as List).map((e) => Map<String, dynamic>.from(e as Map)))
          : null,
    );
  }
}

/// Persists per-connection chat history in Hive.
class ChatHistoryService {
  static const _boxName = 'chat_history';
  static const _maxMessages = 100;

  static String _key(String connectionId) => 'chat_$connectionId';

  static Future<Box> _box() async {
    if (Hive.isBoxOpen(_boxName)) return Hive.box(_boxName);
    return Hive.openBox(_boxName);
  }

  static Future<List<PersistedChatMessage>> load(String connectionId) async {
    final box = await _box();
    final raw = box.get(_key(connectionId));
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw as String) as List;
      return list
          .map((e) =>
              PersistedChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(
      String connectionId, List<PersistedChatMessage> messages) async {
    final box = await _box();
    final trimmed = messages.length > _maxMessages
        ? messages.sublist(messages.length - _maxMessages)
        : messages;
    await box.put(_key(connectionId), jsonEncode(trimmed.map((m) => m.toJson()).toList()));
  }

  static Future<void> clear(String connectionId) async {
    final box = await _box();
    await box.delete(_key(connectionId));
  }
}
