import 'package:flutter/material.dart';
import 'package:tyrios_lite/di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  runApp(const TyriosApp());
}

/// Composition root placeholder. Feature wiring is added after DI is in place.
class TyriosApp extends StatelessWidget {
  const TyriosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TYRIOS Field Sales Lite',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F4C81)),
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(child: Text('TYRIOS Field Sales Lite')),
      ),
    );
  }
}
