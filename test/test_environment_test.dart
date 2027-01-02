import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/test_environment.dart';
import 'package:ludo/ui/home_screen.dart';

void main() {
  test('só os endereços de teste contam como ambiente de testes', () {
    bool dev(String link) => isTestAddress(Uri.parse(link));
    expect(dev('https://dev.vludo.com.br/play/'), isTrue);
    expect(dev('https://vludo-server-dev.fly.dev/app/'), isTrue);
    expect(dev('https://vludo.com.br/play/'), isFalse);
    expect(dev('https://vludo-server.fly.dev/app/'), isFalse);
  });

  testWidgets('o jogo oficial não tem a faixa', (tester) async {
    await tester.pumpWidget(const LudoApp());
    expect(find.text(TestEnvironmentFrame.label), findsNothing);
  });

  for (final (name, size) in const [
    ('em pé', Size(360, 640)),
    ('deitado', Size(640, 360)),
  ]) {
    testWidgets('a faixa fica acima da tela: $name', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const LudoApp(testEnvironment: true));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(TestEnvironmentFrame.label), findsOneWidget);
      expect(tester.getRect(find.byType(HomeScreen)).top, 24 + 18);
      expect(tester.takeException(), isNull);
    });
  }
}
