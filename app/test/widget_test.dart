import 'package:flutter_test/flutter_test.dart';
import 'package:tyrios_lite/main.dart';

void main() {
  testWidgets('renders the app shell', (tester) async {
    await tester.pumpWidget(const TyriosApp());

    expect(find.text('TYRIOS Field Sales Lite'), findsOneWidget);
  });
}
