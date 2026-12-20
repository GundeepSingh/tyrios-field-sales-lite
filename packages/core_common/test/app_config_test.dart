import 'package:core_common/core_common.dart';
import 'package:test/test.dart';

void main() {
  test('maps the prod flavor to the production API', () {
    final config = AppConfig.fromFlavor('prod');

    expect(config.flavor, AppFlavor.prod);
    expect(config.appName, 'TYRIOS Field Sales Lite');
    expect(config.baseUrl, 'https://api.tyrios.lite');
  });

  test('defaults unknown or missing flavors to dev', () {
    expect(AppConfig.fromFlavor(null).baseUrl, 'https://dev-api.tyrios.lite');
    expect(AppConfig.fromFlavor('dev').appName, 'TYRIOS Lite Dev');
  });
}
