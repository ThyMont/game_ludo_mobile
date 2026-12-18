import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('tela inicial mostra os modos de jogo', (tester) async {
    await tester.pumpWidget(const LudoApp());

    expect(find.text('Ludo'), findsOneWidget);
    expect(find.text('Jogar contra a máquina'), findsOneWidget);
    expect(find.text('Multiplayer local (em breve)'), findsOneWidget);
    expect(find.text('Online (em breve)'), findsOneWidget);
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
    for (final texto in [
      'Ludo',
      'Jogar contra a máquina',
      'Online (em breve)',
    ]) {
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

    await tester.scrollUntilVisible(find.text('Online (em breve)'), 50);
    final baseLivre = tela.height - barraDe3Botoes / densidade;
    expect(
      tester.getRect(find.text('Online (em breve)')).bottom,
      lessThanOrEqualTo(baseLivre),
    );
  });
}
