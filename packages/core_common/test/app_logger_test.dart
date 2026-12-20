import 'package:core_common/core_common.dart';
import 'package:test/test.dart';

void main() {
  test('exposes stable log names for leads and sync', () {
    const logger = AppLogger();

    expect(logger.enabled, isTrue);
    expect(AppLogger.leads, 'tyrios.leads');
    expect(AppLogger.sync, 'tyrios.sync');
    expect(AppLogger.auth, 'tyrios.auth');
    expect(AppLogger.dio, 'tyrios.dio');
  });

  test('skips writes when logging is disabled', () {
    const logger = AppLogger(enabled: false);

    expect(() => logger.info(AppLogger.leads, 'save'), returnsNormally);
    expect(
      () => logger.error(AppLogger.sync, 'sync failed', error: 'offline'),
      returnsNormally,
    );
  });
}
