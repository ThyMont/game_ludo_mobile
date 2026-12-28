import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/app_features.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/main.dart';
import 'package:ludo/online/online_client.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_scope.dart';
import 'package:ludo/ui/brand/logo.dart';
import 'package:ludo/ui/brand/mascot.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:ludo/ui/home_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('tela inicial mostra os modos de jogo', (tester) async {
    await tester.pumpWidget(const LudoApp());

    expect(find.text('V-Ludo'), findsOneWidget);
    expect(find.text('Jogo local'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
  });

  testWidgets('avisa quando o servidor online não responde', (tester) async {
    var up = false;
    var checks = 0;
    await tester.pumpWidget(
      LudoApp(
        serverProbe: (_) async {
          checks++;
          return up ? ServerCheck.up : ServerCheck.down;
        },
      ),
    );
    await tester.pump();
    expect(find.text('Servidor indisponível no momento'), findsOneWidget);

    // Confere de novo depois de um tempo; quando volta, o aviso some.
    up = true;
    await tester.pump(const Duration(seconds: 21));
    expect(checks, 2);
    expect(find.text('Servidor indisponível no momento'), findsNothing);

    // Caiu de novo: aparece na conferida seguinte.
    up = false;
    await tester.pump(const Duration(seconds: 31));
    expect(find.text('Servidor indisponível no momento'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  group('Loja e Personagens', () {
    Future<void> open(WidgetTester tester, Size size, AppFeatures f) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const LudoApp());
      if (f != AppFeatures.current) {
        Navigator.of(tester.element(find.byType(HomeScreen))).pushReplacement(
          PageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            pageBuilder: (_, _, _) => HomeScreen(features: f),
          ),
        );
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    }

    for (final size in const [Size(412, 892), Size(892, 412)]) {
      final name = size.width > size.height ? 'deitada' : 'em pé';

      testWidgets('ocultos, com a tela equilibrada ($name)', (tester) async {
        await open(tester, size, AppFeatures.current);
        expect(find.text('Loja'), findsNothing);
        expect(find.text('Personagens'), findsNothing);

        final middle = size.width / 2;
        expect(
          tester.getCenter(find.text('Jogo local')).dx,
          closeTo(middle, 1),
        );
        final left = middle - tester.getCenter(find.text('Personalizar')).dx;
        final right = tester.getCenter(find.text('Online')).dx - middle;
        expect(left, closeTo(right, 1));
      });

      testWidgets('aparecem quando ligados ($name)', (tester) async {
        await open(
          tester,
          size,
          const AppFeatures(characters: true, shop: true),
        );
        final middle = size.width / 2;
        final left = middle - tester.getCenter(find.text('Personagens')).dx;
        final right = tester.getCenter(find.text('Loja')).dx - middle;
        expect(left, closeTo(right, 1));
      });
    }
  });

  testWidgets('trocar o estilo muda o logo na hora', (tester) async {
    await tester.pumpWidget(const LudoApp());
    MascotPainter mascote() => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(GameMascot),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((w) => w.painter)
        .whereType<MascotPainter>()
        .single;
    final classico = mascote().color;

    AppScope.of(tester.element(find.byType(HomeScreen))).settings.boardStyle =
        BoardStyleId.wood;
    await tester.pump();

    expect(mascote().color, isNot(classico));
    expect(
      mascote().color,
      boardStyleFor(BoardStyleId.wood).pieceColor(PlayerColor.red),
    );
  });

  // Barra de navegação com 3 botões: ~48dp embaixo; barra de status: ~24dp.
  // Medidas em pixels físicos com densidade 2,75 (telefone comum).
  const densidade = 2.75;
  const barraDeStatus = 24 * densidade;
  const barraDe3Botoes = 48 * densidade;

  Future<void> montarTela(WidgetTester tester, Size tamanhoDp) async {
    tester.view.devicePixelRatio = densidade;
    tester.view.physicalSize = tamanhoDp * densidade;
    const padding = FakeViewPadding(top: barraDeStatus, bottom: barraDe3Botoes);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const LudoApp());
  }

  void conferirQueNadaFicaSobAsBarras(WidgetTester tester, Size tamanhoDp) {
    final topoLivre = barraDeStatus / densidade;
    final baseLivre = tamanhoDp.height - barraDe3Botoes / densidade;
    for (final texto in ['V-Ludo', 'Jogo local', 'Online']) {
      final caixa = tester.getRect(find.text(texto));
      expect(caixa.top, greaterThanOrEqualTo(topoLivre), reason: texto);
      expect(caixa.bottom, lessThanOrEqualTo(baseLivre), reason: texto);
    }
  }

  testWidgets('conteúdo fica acima da barra de 3 botões (retrato)', (
    tester,
  ) async {
    const tela = Size(392, 850);
    await montarTela(tester, tela);
    expect(tester.takeException(), isNull);
    conferirQueNadaFicaSobAsBarras(tester, tela);
  });

  testWidgets(
    'conteúdo fica acima da barra de 3 botões (paisagem), sem rolar',
    (tester) async {
      const tela = Size(850, 392);
      await montarTela(tester, tela);
      expect(tester.takeException(), isNull);
      expect(find.byType(Scrollable), findsNothing);
      conferirQueNadaFicaSobAsBarras(tester, tela);
    },
  );

  testWidgets('partida local e online guardadas cabem juntas', (tester) async {
    for (final tela in const [Size(360, 640), Size(640, 360)]) {
      final store = MemoryStore({
        'ludo.language': 'fr',
        'ludo.textSize': 'large',
        'ludo.online.session': 'x',
      });
      await GameSaves(store).save(
        SavedGame(
          setup: LocalGameSetup.standard,
          state: GameState.initial(PlayerColor.values),
        ),
      );
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = tela;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(LudoApp(store: store));
      expect(tester.takeException(), isNull);
      for (final texto in [
        'Reprendre la partie',
        'Reprendre la partie en ligne',
      ]) {
        final caixa = tester.getRect(find.text(texto));
        expect(caixa.left, greaterThanOrEqualTo(0), reason: texto);
        expect(caixa.right, lessThanOrEqualTo(tela.width), reason: texto);
      }
    }
  });
}
