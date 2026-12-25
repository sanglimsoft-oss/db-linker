import 'package:hive/hive.dart';

enum DbType { supabase, pinecone }

class DbConnection extends HiveObject {
  final String id;
  String name;
  DbType dbType;
  String hostUrl;
  DateTime createdAt;

  DbConnection({
    required this.id,
    required this.name,
    required this.dbType,
    required this.hostUrl,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}

class DbTypeAdapter extends TypeAdapter<DbType> {
  @override
  final int typeId = 0;

  @override
  DbType read(BinaryReader reader) {
    final index = reader.readByte();
    return DbType.values[index];
  }

  @override
  void write(BinaryWriter writer, DbType obj) {
    writer.writeByte(obj.index);
  }
}

class DbConnectionAdapter extends TypeAdapter<DbConnection> {
  @override
  final int typeId = 1;

  @override
  DbConnection read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      final key = reader.readByte();
      final value = reader.read();
      if (key <= 4) fields[key] = value; // skip removed field 5 (keyType)
    }
    return DbConnection(
      id: fields[0] as String,
      name: fields[1] as String,
      dbType: fields[2] as DbType,
      hostUrl: fields[3] as String,
      createdAt: fields[4] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, DbConnection obj) {
    writer.writeByte(5);
    writer
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.dbType)
      ..writeByte(3)
      ..write(obj.hostUrl)
      ..writeByte(4)
      ..write(obj.createdAt);
  }
}
