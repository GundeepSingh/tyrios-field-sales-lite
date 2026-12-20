import 'package:core_sync/core_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const resolver = ConflictResolver();

  test('LastWriteWin lets the newer server timestamp win', () {
    expect(
      resolver.serverWins(
        localUpdatedAt: DateTime.utc(2026, 4, 1, 10),
        serverUpdatedAt: DateTime.utc(2026, 4, 1, 11),
      ),
      isTrue,
    );
  });

  test('LastWriteWin keeps the newer local timestamp', () {
    expect(
      resolver.serverWins(
        localUpdatedAt: DateTime.utc(2026, 4, 1, 12),
        serverUpdatedAt: DateTime.utc(2026, 4, 1, 11),
      ),
      isFalse,
    );
  });

  test('LastWriteWin keeps the local copy when timestamps are equal', () {
    final timestamp = DateTime.utc(2026, 4, 1, 12);

    expect(
      resolver.serverWins(
        localUpdatedAt: timestamp,
        serverUpdatedAt: timestamp,
      ),
      isFalse,
    );
  });
}
