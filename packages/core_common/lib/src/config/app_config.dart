enum AppFlavor { dev, prod }

/// Environment values resolved by the composition root.
class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.baseUrl,
    this.appName = 'TYRIOS Field Sales Lite',
    this.loginTitle = 'TYRIOS Field Sales',
    this.useMockApi = true,
  });

  factory AppConfig.fromFlavor(String? flavor) {
    return switch (flavor) {
      'prod' => prod,
      _ => dev,
    };
  }

  static const dev = AppConfig(
    flavor: AppFlavor.dev,
    appName: 'TYRIOS Lite Dev',
    loginTitle: 'TYRIOS Dev Portal',
    baseUrl: 'https://dev-api.tyrios.lite',
  );

  static const prod = AppConfig(
    flavor: AppFlavor.prod,
    baseUrl: 'https://api.tyrios.lite',
  );

  final AppFlavor flavor;
  final String appName;
  final String loginTitle;
  final String baseUrl;
  final bool useMockApi;
  final String mockEmail = 'rep1@tyrios.test';
  final String mockPassword = 'Pass@123';

  bool get isDev => flavor == AppFlavor.dev;
}
