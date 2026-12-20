import 'dart:io';

import 'package:core_storage/core_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  late Directory hiveDir;
  late HiveStorage storage;

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('tyrios_hive_storage_');
    storage = HiveStorage();
    await storage.init(path: hiveDir.path);
  });

  tearDown(() async {
    await storage.dispose();
    if (hiveDir.existsSync()) {
      await hiveDir.delete(recursive: true);
    }
  });

  test('does not open boxes during initialization', () {
    expect(storage.isBoxOpen(HiveBoxes.leads), isFalse);
    expect(storage.isBoxOpen(HiveBoxes.syncQueue), isFalse);
    expect(storage.isBoxOpen(HiveBoxes.syncMeta), isFalse);
  });

  test('opens a typed box lazily and round-trips a lead record', () async {
    final box = await storage.leadsBox();
    final lead = LeadRecord(
      id: 'lead-1',
      name: 'Ada',
      company: 'Tyrios',
      phone: '9999999999',
      status: 'new',
      assignedTo: 'rep-1',
      version: 1,
      updatedAt: DateTime.utc(2026),
    );

    await box.put(lead.id, lead);
    final stored = box.get(lead.id);

    expect(storage.isBoxOpen(HiveBoxes.leads), isTrue);
    expect(stored?.name, 'Ada');
    expect(stored?.updatedAt, DateTime.utc(2026));
    expect(Hive.isAdapterRegistered(1), isTrue);
  });
}
