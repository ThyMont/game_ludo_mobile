import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:material_ui/material_ui.dart';

import 'game_screen_test.dart' show calmAnimations, usePhone;

void main() {
  group('TextSize.scale', () {
    test('médio num celular comum fica em 100%', () {
      expect(TextSize.medium.scale(screen: const Size(392, 850)), 1.0);
    });
    test('pequeno < médio < grande', () {
      const s = Size(392, 850);
      expect(TextSize.small.scale(screen: s), lessThan(1));
      expect(TextSize.large.scale(screen: s), greaterThan(1));
    });
    test('acompanha a tela, com limites', () {
      expect(
        TextSize.medium.scale(screen: const Size(320, 640)),
        closeTo(0.9, 1e-9),
      );
      expect(
        TextSize.medium.scale(screen: const Size(800, 1280)),
        closeTo(1.3, 1e-9),
      );
      // Deitado vale o lado menor.
      expect(TextSize.medium.scale(screen: const Size(850, 392)), 1.0);
    });
    test('soma com a fonte do celular, até 200%', () {
      expect(
        TextSize.large.scale(screen: const Size(800, 1280), system: 2),
        2.0,
      );
    });
  });

  testWidgets('a escolha fica salva e muda o texto na hora', (tester) async {
    usePhone(tester);
    final store = MemoryStore();
    await tester.pumpWidget(LudoApp(store: store));
    await tester.pumpAndSettle();
    double scale() =>
        MediaQuery.textScalerOf(tester.element(find.text('Jogo local')))
            .scale(10) /
        10;
    final medium = scale();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grande'));
    await tester.pumpAndSettle();
    expect(store.read('ludo.textSize'), 'large');
    expect(scale(), closeTo(medium * 1.2, 1e-6));
  });

  // Texto grande em telas pequenas: nada pode estourar.
  for (final (name, size) in [
    ('celular pequeno', const Size(360, 720)),
    ('celular pequeno deitado', const Size(720, 360)),
    ('celular comum', const Size(412, 900)),
  ]) {
    testWidgets('texto grande cabe: $name', (tester) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = size * 3;
      addTearDown(tester.view.reset);
      calmAnimations(tester);
      await tester.pumpWidget(
        LudoApp(
          store: MemoryStore({
            'ludo.textSize': 'large',
            'ludo.tutorialSeen': 'true',
          }),
        ),
      );
      await tester.pumpAndSettle();

      // Configurações, até o fim.
      await tester.tap(find.byTooltip('Configurações'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Sobre o V-Ludo'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('Sobre o V-Ludo'))).pop();
      await tester.pumpAndSettle();

      // Perfil.
      await tester.tap(find.textContaining(RegExp(r'^\S+ \S+ \d\d$')));
      await tester.pumpAndSettle();
      expect(find.text('Perfil'), findsOneWidget);
      await tester.tap(find.byTooltip('Editar perfil'));
      await tester.pumpAndSettle();
      expect(find.text('Cor preferida'), findsOneWidget);
      Navigator.of(tester.element(find.text('Cor preferida'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();

      // Nova partida e jogo.
      await tester.ensureVisible(find.text('Jogo local'));
      await tester.tap(find.text('Jogo local'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Iniciar partida'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Iniciar partida'));
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'^\S+ \S+ \d\d$')), findsWidgets);
    });
  }
}
