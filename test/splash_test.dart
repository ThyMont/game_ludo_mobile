import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/ui/splash_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a abertura mostra o V-Ludo e segue sozinha', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SplashScreen(next: Text('Início'))),
    );
    expect(find.bySemanticsLabel('V-Ludo'), findsOneWidget);
    expect(find.text('Início'), findsNothing);
    await tester.pump(SplashScreen.duration);
    await tester.pumpAndSettle();
    expect(find.text('Início'), findsOneWidget);
  });

  testWidgets('um toque pula a abertura', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SplashScreen(next: Text('Início'))),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(SplashScreen));
    await tester.pumpAndSettle();
    expect(find.text('Início'), findsOneWidget);
  });
}
