import 'dart:io';

import 'package:core_storage/core_storage.dart';
import 'package:flutter_test/flutter_test.dart';

/// Opens a real Hive store in a temp directory for repository tests.
class HiveTestHarness {
  HiveTestHarness._(this.directory, this.storage);

  final Directory directory;
  HiveStorage storage;

  static Future<HiveTestHarness> open(String prefix) async {
    final directory = await Directory.systemTemp.createTemp(prefix);
    final storage = HiveStorage();
    await storage.init(path: directory.path);
    return HiveTestHarness._(directory, storage);
  }

  Future<void> reopen() async {
    await storage.dispose();
    storage = HiveStorage();
    await storage.init(path: directory.path);
  }

  Future<void> close() async {
    await storage.dispose();
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  }
}

Future<void> waitForWatch(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 2),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out waiting for a Hive watch event.');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
