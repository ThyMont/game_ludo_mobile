import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/audio/sound_effects.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/progress/profile.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_scope.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/characters/capture_scene.dart';
import 'package:ludo/ui/characters/figure_painter.dart';
import 'package:ludo/ui/characters/figures.dart';
import 'package:ludo/ui/characters_screen.dart';
import 'package:ludo/ui/style/style_colors.dart';
import 'package:material_ui/material_ui.dart';

import 'piece_motion_test.dart' show RecordingPlayer;

GameState _state(Map<PlayerColor, List<int>> pieces) => GameState(
  players: PlayerColor.values,
  pieces: {
    for (final c in PlayerColor.values)
      c: pieces[c] ?? const [inBase, inBase, inBase, inBase],
  },
  currentPlayerIndex: 0,
  phase: TurnPhase.awaitingRoll,
);

/// Progresso de [color] na mesma casa em que o vermelho está em [red].
int _meet(PlayerColor color, int red) =>
    (red - color.startSquare) % trackLength;

void main() {
  test('todas as figuras desenham', () {
    for (final figure in Figure.values) {
      final canvas = Canvas(ui.PictureRecorder());
      paintFigure(canvas, figure, const Color(0xFFD64545));
    }
  });

  test('caminho SVG: relativos, arcos e curvas emendadas', () {
    final box = parseSvgPath('M10 10h20v-5l-20 0zm40 0a5 5 0 1 0 0-10')
        .getBounds();
    expect(box.left, closeTo(10, 0.1));
    expect(box.top, closeTo(0, 0.1));
    expect(parseSvgPath('M0 0q5-5 10 0t10 0').getBounds().right, 20);
  });

  group('perfil', () {
    test('guarda o personagem no aparelho', () {
      final store = MemoryStore();
      final profile = ProfileStore(store);
      expect(profile.profile.character, PieceCharacter.pin);
      profile.update(character: PieceCharacter.robot);
      expect(ProfileStore(store).profile.character, PieceCharacter.robot);
    });

    test('personagem de uma versão mais nova vira o peão', () {
      final json = ProfileStore(MemoryStore()).profile.toJson()
        ..['character'] = 'princess';
      expect(PlayerProfile.fromJson(json)!.character, PieceCharacter.pin);
    });
  });

  group('partida local', () {
    test('cada máquina ganha um personagem diferente', () {
      for (var seed = 0; seed < 20; seed++) {
        final setup = LocalGameSetup.standard.drawCharacters(
          PieceCharacter.frog,
          math.Random(seed),
        );
        expect(setup.characters[PlayerColor.red], PieceCharacter.frog);
        expect(setup.characters.values.toSet(), hasLength(4));
        expect(setup.characters.values, isNot(contains(PieceCharacter.pin)));
      }
    });

    test('a partida salva lembra os personagens; as antigas também abrem', () {
      final setup = LocalGameSetup.standard.drawCharacters(PieceCharacter.pin);
      final json = jsonDecode(jsonEncode(setup.toJson())) as Map;
      final back = LocalGameSetup.fromJson(json.cast());
      expect(back.characters, setup.characters);
      expect(back.seats, setup.seats);

      final old = LocalGameSetup.fromJson(LocalGameSetup.standard.toJson());
      expect(old.characters, isEmpty);
    });
  });

  for (final isometric in [false, true]) {
    for (final character in PieceCharacter.values) {
      testWidgets('captura: ${character.name}, ${isometric ? '3D' : '2D'}', (
        tester,
      ) async {
        // Em volta do tabuleiro, para os quatro lados, com duas vítimas
        // numa delas.
        for (final (from, to) in [(1, 2), (9, 12), (15, 20), (29, 31)]) {
          final state = ValueNotifier(
            _state({
              PlayerColor.red: [from, inBase, inBase, inBase],
              PlayerColor.yellow: [
                _meet(PlayerColor.yellow, to),
                inBase,
                inBase,
                inBase,
              ],
              if (from == 15)
                PlayerColor.blue: [
                  _meet(PlayerColor.blue, to),
                  inBase,
                  inBase,
                  inBase,
                ],
            }),
          );
          await tester.pumpWidget(
            MaterialApp(
              home: ValueListenableBuilder(
                valueListenable: state,
                builder: (_, value, _) => BoardView(
                  key: ValueKey(from),
                  state: value,
                  selectableMoves: const [],
                  onPick: (_) {},
                  isometric: isometric,
                  characters: {
                    PlayerColor.red: character,
                    PlayerColor.yellow: PieceCharacter.octopus,
                  },
                ),
              ),
            ),
          );
          state.value = _state({
            PlayerColor.red: [to, inBase, inBase, inBase],
          });
          await tester.pump();
          var scenes = 0;
          for (var i = 0; i < 60; i++) {
            await tester.pump(const Duration(milliseconds: 60));
            scenes += tester
                .widgetList<CustomPaint>(find.byType(CustomPaint))
                .where((p) => p.painter is CaptureScene)
                .length;
          }
          expect(scenes, greaterThan(10));
          await tester.pumpAndSettle();
        }
      });
    }
  }

  testWidgets('escolher um personagem na tela', (tester) async {
    final store = MemoryStore();
    final settings = AppSettings(store);
    final profile = ProfileStore(store);
    final sounds = RecordingPlayer();
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(392, 1000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        settings: settings,
        saves: GameSaves(store),
        sounds: SoundEffects(settings, sounds),
        profile: profile,
        child: BoardStyleScope(
          settings: settings,
          child: const MaterialApp(home: CharactersScreen()),
        ),
      ),
    );
    expect(find.text('Em uso'), findsOneWidget);
    await tester.tap(find.text('Sapo'));
    await tester.pump();
    expect(profile.profile.character, PieceCharacter.pin, reason: 'só prévia');
    expect(find.textContaining('Linguada'), findsOneWidget);
    // A prévia mostra a captura, em silêncio.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    expect(sounds.played, isEmpty);

    await tester.tap(find.text('Usar'));
    await tester.pump();
    expect(profile.profile.character, PieceCharacter.frog);
    expect(find.text('Usar'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
