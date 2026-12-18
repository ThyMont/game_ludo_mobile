import 'package:audioplayers/audioplayers.dart';

import '../ui/style/board_style.dart';
import 'sound_effects.dart';

/// Cria o tocador de sons do Android e do iOS.
SoundPlayer createPlatformSoundPlayer() => AudioSoundPlayer();

/// Toca os sons com o pacote audioplayers, num modo de baixa latência para
/// acompanhar os passos rápidos das peças.
class AudioSoundPlayer implements SoundPlayer {
  AudioSoundPlayer();

  final Map<String, Future<AudioPool>> _pools = {};

  Future<AudioPool> _pool(SoundEffect effect, BoardStyleId style) =>
      _pools.putIfAbsent(
        soundAsset(effect, style),
        () => AudioPool.createFromAsset(
          path: soundAsset(effect, style),
          maxPlayers: effect == SoundEffect.step ? 3 : 2,
          playerMode: PlayerMode.lowLatency,
        ),
      );

  @override
  Future<void> preload(BoardStyleId style) async {
    for (final effect in SoundEffect.values) {
      try {
        await _pool(effect, style);
      } on Object {
        _pools.remove(soundAsset(effect, style));
      }
    }
  }

  @override
  void play(SoundEffect effect, BoardStyleId style) {
    // Som é enfeite: se falhar (ex.: navegador sem permissão de áudio),
    // o jogo segue em silêncio.
    _pool(effect, style).then((pool) => pool.start()).catchError((Object _) {
      _pools.remove(soundAsset(effect, style));
      return () async {};
    });
  }
}
