import 'package:hive_ce/hive.dart';

import '../../models/sync_entry.dart';

class SyncEntryAdapter extends TypeAdapter<SyncEntry> {
  @override
  final int typeId = 2;

  @override
  SyncEntry read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < fieldCount; i++) reader.readByte(): reader.read(),
    };

    return SyncEntry(
      id: fields[0] as String,
      entityType: fields[1] as String,
      entityId: fields[2] as String,
      operation: fields[3] as String,
      payload: Map<String, dynamic>.from(fields[4] as Map),
      createdAt: fields[5] as DateTime,
      retryCount: fields[6] as int,
    );
  }

  @override
  void write(BinaryWriter writer, SyncEntry obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.entityType)
      ..writeByte(2)
      ..write(obj.entityId)
      ..writeByte(3)
      ..write(obj.operation)
      ..writeByte(4)
      ..write(obj.payload)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.retryCount);
  }
}
