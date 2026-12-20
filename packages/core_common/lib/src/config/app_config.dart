enum AppFlavor { dev, prod }

/// Environment values resolved by the composition root.
class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.baseUrl,
    this.useMockApi = true,
  });

  final AppFlavor flavor;
  final String baseUrl;
  final bool useMockApi;

  bool get isDev => flavor == AppFlavor.dev;
}
