import 'package:hive_ce/hive.dart';

import '../../models/lead_record.dart';

class LeadRecordAdapter extends TypeAdapter<LeadRecord> {
  @override
  final int typeId = 1;

  @override
  LeadRecord read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < fieldCount; i++) reader.readByte(): reader.read(),
    };

    return LeadRecord(
      id: fields[0] as String,
      name: fields[1] as String,
      company: fields[2] as String,
      phone: fields[3] as String,
      status: fields[4] as String,
      assignedTo: fields[5] as String,
      version: fields[6] as int,
      updatedAt: fields[7] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, LeadRecord obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.company)
      ..writeByte(3)
      ..write(obj.phone)
      ..writeByte(4)
      ..write(obj.status)
      ..writeByte(5)
      ..write(obj.assignedTo)
      ..writeByte(6)
      ..write(obj.version)
      ..writeByte(7)
      ..write(obj.updatedAt);
  }
}
