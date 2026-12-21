import 'dart:ui' show PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/ui/colors.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:ludo/ui/style/dogs_style.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('cada cor é um cachorro diferente, com cor própria', () {
    final breeds = PlayerColor.values.map(DogBreed.of).toSet();
    expect(breeds, hasLength(4));
    const style = DogsStyle();
    expect(PlayerColor.values.map(style.pieceColor).toSet(), hasLength(4));
    expect(style.trail, TrailKind.paws);
  });

  test('Cães aparece nas configurações como estilo comum', () {
    expect(BoardStyleId.dogs.available, isTrue);
    expect(BoardStyleId.dogs.special, isFalse);
    expect(boardStyleFor(BoardStyleId.dogs), isA<DogsStyle>());
  });

  testWidgets('tabuleiro, peças e fundo desenham sem erro', (tester) async {
    const style = DogsStyle();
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
    for (var turns = 0; turns < 4; turns++) {
      style.paintBoard(
        canvas,
        const Size(450, 450),
        LudoPalette.light,
        turn: PlayerColor.values[turns],
        quarterTurns: turns,
      );
    }
    style.background(Brightness.dark)!.paint(canvas, const Size(400, 800));
    recorder.endRecording();
  });
}
