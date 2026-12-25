import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/ui/colors.dart';
import 'package:ludo/ui/end_screen.dart';
import 'package:ludo/ui/still_paint.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:ludo/ui/style/trail.dart';
import 'package:material_ui/material_ui.dart';

class _Counting extends CustomPainter {
  _Counting(this.kind, this.log);

  final int kind;
  final List<int> log;

  @override
  void paint(Canvas canvas, Size size) {
    log.add(kind);
    canvas.drawRect(Offset.zero & size, Paint());
  }

  @override
  bool shouldRepaint(_Counting old) => old.kind != kind;
}

/// Conta os borrões pedidos ao desenhar.
class _BlurCounter implements Canvas {
  int blurs = 0;

  @override
  dynamic noSuchMethod(Invocation call) {
    for (final a in call.positionalArguments) {
      if (a is Paint && (a.maskFilter != null || a.imageFilter != null)) {
        blurs++;
      }
    }
    return null;
  }
}

void main() {
  setUp(StillCache.instance.clear);

  testWidgets('o desenho parado é feito uma vez por estado', (tester) async {
    final log = <int>[];
    Future<void> show(int kind) => tester.pumpWidget(
      Center(
        child: SizedBox.square(
          dimension: 100,
          child: StillPaint(painter: _Counting(kind, log)),
        ),
      ),
    );
    await show(1);
    await show(1);
    await show(2);
    // Voltar a um estado já visto (a vez de uma cor) não desenha de novo.
    await show(1);
    await show(2);
    expect(log, [1, 2]);
    expect(StillCache.instance.length, 2);
  });

  testWidgets('voltando do segundo plano a imagem é refeita', (tester) async {
    final log = <int>[];
    await tester.pumpWidget(StillPaint(painter: _Counting(1, log)));
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(log, [1, 1]);
    expect(tester.takeException(), isNull);
  });

  // Borrão em coisa animada é o que travava o Neon: a placa de vídeo refaz
  // cada um a cada quadro.
  for (final id in BoardStyleId.values) {
    test('${id.name}: rastro e peões sem borrão a cada quadro', () {
      final style = boardStyleFor(id);
      final trail = _BlurCounter();
      for (var ms = 0; ms < 1500; ms += 100) {
        final frame = _BlurCounter();
        paintTrail(frame, 27, style.trail, [
          for (var i = 0; i < 70; i++)
            TrailMark(
              at: Offset(i * 0.05, 3),
              color: const ui.Color(0xFFFF3D7F),
              born: Duration(milliseconds: i * 8),
              heading: const Offset(1, 0),
              seed: i,
              owner: PlayerColor.values[i % 4],
            ),
        ], Duration(milliseconds: 560 + ms));
        trail.blurs = math.max(trail.blurs, frame.blurs);
      }
      // O rastro de luz do Neon borra a faixa inteira de uma vez.
      expect(trail.blurs, lessThanOrEqualTo(1));

      final pawns = _BlurCounter();
      for (final color in PlayerColor.values) {
        for (final lifted in [true, false]) {
          final pawn = style.pawn(
            color: color,
            width: 26,
            palette: LudoPalette.light,
            lifted: lifted,
            selectable: false,
          ) as CustomPaint;
          pawn.painter!.paint(pawns, pawn.size);
          pawn.foregroundPainter?.paint(pawns, pawn.size);
        }
      }
      expect(pawns.blurs, 0);
    });
    test('${id.name}: fim de partida sem borrão a cada quadro', () {
      final canvas = _BlurCounter();
      for (final won in [true, false]) {
        for (var t = 0.0; t < 6; t += 0.3) {
          EndEffectPainter(
            style: id,
            won: won,
            time: t,
            colors: [
              for (final c in PlayerColor.values)
                boardStyleFor(id).pieceColor(c),
            ],
            winnerColor: const Color(0xFFFF3D7F),
          ).paint(canvas, const Size(827, 386));
        }
      }
      expect(canvas.blurs, 0);
    });
  }
}
