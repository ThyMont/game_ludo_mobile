import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/ui/still_paint.dart';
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

  test('o rastro de luz usa um borrão só, com qualquer tamanho', () {
    final canvas = _BlurCounter();
    paintTrail(canvas, 27, TrailKind.light, [
      for (var i = 0; i < 70; i++)
        TrailMark(
          at: Offset(i * 0.05, 3),
          color: const ui.Color(0xFFFF3D7F),
          born: Duration(milliseconds: i * 8),
          owner: PlayerColor.red,
        ),
    ], const Duration(milliseconds: 560));
    expect(canvas.blurs, 1);
  });
}
