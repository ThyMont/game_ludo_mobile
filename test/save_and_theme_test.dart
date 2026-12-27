import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:material_ui/material_ui.dart';

import 'game/saved_game_test.dart' show midMove;
import 'game_screen_test.dart' show usePhone;

void main() {
  testWidgets('desistir pergunta antes e, confirmando, encerra a partida', (
    tester,
  ) async {
    usePhone(tester);
    final store = MemoryStore({
      'ludo.savedGame': jsonEncode(midMove().toJson()),
    });
    await tester.pumpWidget(LudoApp(store: store));
    await tester.tap(find.text('Continuar partida'));
    await tester.pumpAndSettle();

    // Arrependeu: a partida segue.
    await tester.tap(find.byTooltip('Desistir da partida'));
    await tester.pumpAndSettle();
    expect(find.text('Desistir da partida?'), findsOneWidget);
    await tester.tap(find.text('Continuar jogando'));
    await tester.pumpAndSettle();
    expect(find.text('Desistir da partida?'), findsNothing);
    expect(store.read('ludo.savedGame'), isNotNull);

    // Confirmou: volta ao menu e não há mais o que continuar.
    await tester.tap(find.byTooltip('Desistir da partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desistir'));
    await tester.pumpAndSettle();
    expect(store.read('ludo.savedGame'), isNull);
    // A desistência conta como derrota no progresso.
    final progress = jsonDecode(store.read('ludo.progress')!) as Map;
    expect(progress['games'], 1);
    expect(progress['wins'], 0);
    expect(progress['resigns'], 1);
    expect(find.text('Jogo local'), findsOneWidget);
    expect(find.text('Continuar partida'), findsNothing);
  });

  testWidgets('partida em andamento aparece como "Continuar partida"', (
    tester,
  ) async {
    usePhone(tester);
    final store = MemoryStore({'ludo.tutorialSeen': 'true'});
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
    expect(find.bySemanticsLabel('Mover peça 2 (vermelho)'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar ao menu'));
    await tester.pumpAndSettle();
  });

  testWidgets('configurações trocam o tema e lembram a escolha', (
    tester,
  ) async {
    final store = MemoryStore({'ludo.tutorialSeen': 'true'});
    await tester.pumpWidget(LudoApp(store: store, version: '1.2.3 (45)'));
    Brightness brightness() =>
        Theme.of(tester.element(find.text('V-Ludo'))).brightness;
    expect(brightness(), Brightness.light); // sistema claro no teste

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Música'), findsOneWidget);
    expect(find.text('Efeitos sonoros'), findsOneWidget);

    // Claro ou escuro fica em Personalizar, junto dos temas.
    await tester.tap(find.textContaining('claro ou escuro'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Escuro'));
    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    expect(store.read('ludo.themeMode'), 'dark');

    // Volumes de 0 a 10: efeitos começam em 8 e a música em 5.
    await tester.ensureVisible(find.byTooltip('Diminuir efeitos sonoros'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Diminuir efeitos sonoros'));
    await tester.pumpAndSettle();
    expect(store.read('ludo.soundVolume'), '7');
    expect(find.byIcon(Icons.volume_up_outlined), findsOneWidget);

    // No zero, o ícone da música fica riscado e o "–" desabilita.
    expect(find.byIcon(Icons.music_off_outlined), findsNothing);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byTooltip('Diminuir música'));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(store.read('ludo.musicVolume'), '0');
    expect(find.byIcon(Icons.music_off_outlined), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byIcon(Icons.remove).first,
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );

    expect(find.text('Versão 1.2.3 (45) · Regras e créditos'), findsOneWidget);

    // A tela "Sobre" abre a partir das configurações.
    await tester.ensureVisible(find.text('Sobre o V-Ludo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sobre o V-Ludo'));
    await tester.pumpAndSettle();
    expect(find.text('Como jogar'.toUpperCase()), findsOneWidget);
    expect(find.text('Versão 1.2.3 (45)'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Jogo local'), findsOneWidget);

    // Abrindo o app de novo, continua escuro.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(LudoApp(store: store));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
  });

  testWidgets('as configurações também abrem durante a partida', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(
      LudoApp(store: MemoryStore({'ludo.tutorialSeen': 'true'})),
    );
    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar partida'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('claro ou escuro'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Escuro'));
    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Escuro'))).brightness,
      Brightness.dark,
    );

    // Volta e a partida continua ali.
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Rolar dado'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar ao menu'));
    await tester.pumpAndSettle();
  });
}
