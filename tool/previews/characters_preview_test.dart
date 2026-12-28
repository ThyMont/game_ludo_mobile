import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/audio/sound_effects.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/progress/profile.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_scope.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/characters_screen.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:ludo/ui/style/style_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Imagens dos personagens: a tela de escolha e, quadro a quadro, a captura
/// de cada um. `flutter test tool/previews/characters_preview_test.dart`
/// grava em build/previews/personagens.
class _Silence implements SoundPlayer {
  @override
  void play(SoundEffect effect, BoardStyleId style, double volume) {}
  @override
  Future<void> preload(BoardStyleId style) async {}
}

final _key = GlobalKey();

Future<ui.Image> _shot(WidgetTester tester, double ratio) async =>
    (await tester.runAsync(
      () => (_key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
          .toImage(pixelRatio: ratio),
    ))!;

Future<void> _save(WidgetTester tester, ui.Image image, String name) =>
    tester.runAsync(() async {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/personagens/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });

Widget _app(
  Widget child, {
  BoardStyleId theme = BoardStyleId.classic,
  PieceCharacter mine = PieceCharacter.frog,
}) {
  final store = MemoryStore();
  final settings = AppSettings(store)..boardStyle = theme;
  return RepaintBoundary(
    key: _key,
    child: AppScope(
      settings: settings,
      saves: GameSaves(store),
      sounds: SoundEffects(settings, _Silence()),
      profile: ProfileStore(store)
        ..update(avatar: PlayerColor.green, character: mine),
      store: store,
      child: BoardStyleScope(
        settings: settings,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Nunito'),
          home: child,
        ),
      ),
    ),
  );
}

GameState _state({required bool after}) => GameState(
  players: PlayerColor.values,
  pieces: {
    PlayerColor.red: [after ? 20 : 17, inBase, inBase, 30],
    PlayerColor.green: [inBase, inBase, 9, 52],
    PlayerColor.yellow: [after ? inBase : 46, inBase, 3, inBase],
    PlayerColor.blue: [inBase, inBase, 12, inBase],
  },
  currentPlayerIndex: 0,
  phase: TurnPhase.awaitingRoll,
);

void main() {
  setUpAll(() async {
    Future<void> f(String n, String p) async =>
        (FontLoader(n)..addFont(
              Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
            ))
            .load();
    await f('Nunito', 'assets/fonts/Nunito.ttf');
    await f('Fredoka', 'assets/fonts/Fredoka.ttf');
    await f(
      'MaterialIcons',
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/'
          'MaterialIcons-Regular.otf',
    );
  });
  for (final flat in [true, false]) {
    testWidgets('capturas ${flat ? '2d' : '3d'}', (tester) async {
      final size = flat ? const Size(390, 390) : const Size(760, 390);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      addTearDown(tester.view.reset);
      const frames = 7;
      final recorder = ui.PictureRecorder();
      final sheet = Canvas(recorder);
      const list = PieceCharacter.values;
      for (final (row, character) in list.indexed) {
        final after = ValueNotifier(false);
        await tester.pumpWidget(
          _app(
            Scaffold(
              key: ValueKey(character),
              body: ValueListenableBuilder(
                valueListenable: after,
                builder: (_, done, _) => Center(
                  child: BoardView(
                    state: _state(after: done),
                    selectableMoves: const [],
                    onPick: (_) {},
                    isometric: !flat,
                    quarterTurns: 2,
                    names: const {
                      PlayerColor.red: 'Thyago',
                      PlayerColor.yellow: 'Ana',
                      PlayerColor.blue: 'Bia',
                    },
                    characters: {
                      PlayerColor.red: character,
                      PlayerColor.yellow:
                          PieceCharacter.values[(character.index + 3) % 9],
                      PlayerColor.blue: PieceCharacter.octopus,
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        after.value = true;
        await tester.pump();
        const move = Move(
          color: PlayerColor.red,
          pieceIndex: 0,
          from: 17,
          to: 20,
          captures: [Capture(PlayerColor.yellow, 0)],
        );
        await tester.pump(PieceMotion.walk(move, character));
        final step = PieceMotion.after(move, character) ~/ (frames - 1);
        for (var i = 0; i < frames; i++) {
          final image = await _shot(tester, 1);
          sheet.drawImage(
            image,
            Offset(i * size.width, row * size.height),
            Paint(),
          );
          await tester.pump(step);
        }
        await tester.pumpAndSettle();
      }
      final image = recorder.endRecording().toImageSync(
        (size.width * frames).round(),
        (size.height * list.length).round(),
      );
      await _save(tester, image, 'capturas-${flat ? '2d' : '3d'}');
    });
  }

  testWidgets('tela de escolha', (tester) async {
    addTearDown(tester.view.reset);
    for (final (name, size) in const [
      ('retrato', Size(392, 830)),
      ('paisagem', Size(827, 386)),
    ]) {
      for (final theme in [BoardStyleId.classic, BoardStyleId.neon]) {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = size;
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_app(const CharactersScreen(), theme: theme));
        await tester.pump(const Duration(milliseconds: 400));
        await _save(tester, await _shot(tester, 2), 'tela-$name-${theme.name}');
      }
    }
    await tester.pumpWidget(const SizedBox());
  });
}
