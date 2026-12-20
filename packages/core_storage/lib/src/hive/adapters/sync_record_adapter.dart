import 'package:hive_ce/hive.dart';

import '../../models/sync_record.dart';

class SyncRecordAdapter extends TypeAdapter<SyncRecord> {
  @override
  final int typeId = 3;

  @override
  SyncRecord read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < fieldCount; i++) reader.readByte(): reader.read(),
    };

    return SyncRecord(
      entityType: fields[0] as String,
      lastSyncedAt: fields[1] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, SyncRecord obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.entityType)
      ..writeByte(1)
      ..write(obj.lastSyncedAt);
  }
}
