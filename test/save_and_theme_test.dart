import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:material_ui/material_ui.dart';

import 'game/saved_game_test.dart' show midMove;
import 'game_screen_test.dart' show usePhone;

void main() {
  testWidgets('partida em andamento aparece como "Continuar partida"', (
    tester,
  ) async {
    usePhone(tester);
    final store = MemoryStore();
    await tester.pumpWidget(LudoApp(store: store));
    expect(find.text('Continuar partida'), findsNothing);

    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar partida'));
    await tester.pumpAndSettle();
    expect(store.read('ludo.savedGame'), isNotNull);

    await tester.tap(find.byTooltip('Voltar ao menu'));
    await tester.pumpAndSettle();
    expect(find.text('Continuar partida'), findsOneWidget);
  });

  testWidgets('continuar retoma a partida de onde parou', (tester) async {
    usePhone(tester);
    final store = MemoryStore({
      'ludo.savedGame': jsonEncode(midMove().toJson()),
    });
    await tester.pumpWidget(LudoApp(store: store));
    await tester.tap(find.text('Continuar partida'));
    await tester.pumpAndSettle();

    expect(
      find.text('Você tirou 3! Toque em uma peça destacada.'),
      findsOneWidget,
    );
    expect(find.text('Amarelo tirou 5 e andou 5 casas.'), findsOneWidget);
    expect(find.bySemanticsLabel('Mover peça 2 (vermelho)'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar ao menu'));
    await tester.pumpAndSettle();
  });

  testWidgets('o botão de tema alterna e lembra a escolha', (tester) async {
    final store = MemoryStore();
    await tester.pumpWidget(LudoApp(store: store));
    Brightness brightness() =>
        Theme.of(tester.element(find.text('Ludo'))).brightness;
    expect(brightness(), Brightness.light); // sistema claro no teste

    await tester.tap(find.byTooltip('Tema: Automático'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tema: Claro'), findsOneWidget);

    await tester.tap(find.byTooltip('Tema: Claro'));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
    expect(store.read('ludo.themeMode'), 'dark');

    // Abrindo o app de novo, continua escuro.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(LudoApp(store: store));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
    expect(find.byTooltip('Tema: Escuro'), findsOneWidget);
  });
}
