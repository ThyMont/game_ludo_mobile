import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:ludo/ui/style/elements_style.dart';
import 'package:ludo/ui/colors.dart';

import 'dart:ui' show PictureRecorder;

import 'package:material_ui/material_ui.dart';

void main() {
  test('cada cor é um elemento, com cor própria', () {
    expect(LudoElement.of(PlayerColor.red), LudoElement.fire);
    expect(LudoElement.of(PlayerColor.yellow), LudoElement.air);
    expect(LudoElement.of(PlayerColor.green), LudoElement.earth);
    expect(LudoElement.of(PlayerColor.blue), LudoElement.water);
    const style = ElementsStyle();
    final colors = PlayerColor.values.map(style.pieceColor).toSet();
    expect(colors, hasLength(4));
  });

  test('Elementos é um tema especial que liga e desliga num lugar só', () {
    expect(BoardStyleId.elements.special, isTrue);
    expect(BoardStyleId.elements.available, BoardStyleId.specialStylesEnabled);
    expect(BoardStyleId.values.where((id) => id.special), [
      BoardStyleId.elements,
    ]);
    expect(boardStyleFor(BoardStyleId.elements), isA<ElementsStyle>());
  });

  testWidgets('tabuleiro, peças e fundo desenham sem erro', (tester) async {
    const style = ElementsStyle();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            for (final c in PlayerColor.values)
              SizedBox(
                width: 40,
                height: 60,
                child: Column(
                  children: [
                    SizedBox.square(
                      dimension: 30,
                      child: style.piece(
                        color: c,
                        diameter: 30,
                        palette: LudoPalette.light,
                        lifted: false,
                        selectable: true,
                      ),
                    ),
                    style.pawn(
                      color: c,
                      width: 18,
                      palette: LudoPalette.light,
                      lifted: false,
                      selectable: false,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    style.paintBoard(
      canvas,
      const Size(450, 450),
      LudoPalette.light,
      turn: PlayerColor.red,
    );
    style.background(Brightness.dark)!.paint(canvas, const Size(400, 800));
    recorder.endRecording();
  });
}
