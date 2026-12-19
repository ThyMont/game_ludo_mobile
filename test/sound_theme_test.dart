import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/audio/sound_effects.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/style/board_style.dart';

class _Recorder implements SoundPlayer {
  final played = <(SoundEffect, BoardStyleId)>[];
  final preloaded = <BoardStyleId>[];

  @override
  void play(SoundEffect effect, BoardStyleId style, double volume) =>
      played.add((effect, style));

  @override
  Future<void> preload(BoardStyleId style) async => preloaded.add(style);
}

void main() {
  test('cada estilo tem todos os sons', () {
    for (final style in BoardStyleId.values) {
      for (final effect in SoundEffect.values) {
        final file = File('assets/${soundAsset(effect, style)}');
        expect(file.existsSync(), isTrue, reason: file.path);
      }
    }
    expect(
      soundAsset(SoundEffect.step, BoardStyleId.classic),
      'sounds/step.wav',
    );
    expect(
      soundAsset(SoundEffect.step, BoardStyleId.wood),
      'sounds/wood/step.wav',
    );
  });

  test('toca e carrega os sons do estilo escolhido', () {
    final settings = AppSettings(MemoryStore());
    final player = _Recorder();
    final sounds = SoundEffects(settings, player);
    expect(player.preloaded, [BoardStyleId.classic]);

    sounds.play(SoundEffect.step);
    settings.boardStyle = BoardStyleId.candy;
    sounds.play(SoundEffect.step);

    expect(player.preloaded, [BoardStyleId.classic, BoardStyleId.candy]);
    expect(player.played, [
      (SoundEffect.step, BoardStyleId.classic),
      (SoundEffect.step, BoardStyleId.candy),
    ]);
    sounds.dispose();
  });
}
