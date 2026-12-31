import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/main.dart';
import 'package:ludo/online/online_client.dart';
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

  testWidgets('trocar o estilo muda o logo na hora', (tester) async {
    await tester.pumpWidget(const LudoApp());
    // O mascote grande do logo (o pequeno é o do perfil, no chip).
    MascotPainter mascote() => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byWidgetPredicate((w) => w is GameMascot && w.size > 100),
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

  testWidgets('tela baixa (paisagem) não estoura e rola até o fim', (
    tester,
  ) async {
    const tela = Size(850, 392);
    await montarTela(tester, tela);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(find.text('Online'), 50);
    final baseLivre = tela.height - barraDe3Botoes / densidade;
    expect(
      tester.getRect(find.text('Online')).bottom,
      lessThanOrEqualTo(baseLivre),
    );
  });
}
