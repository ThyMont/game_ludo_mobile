import 'package:audioplayers/audioplayers.dart';

import 'sound_effects.dart';

/// Cria o tocador de sons do Android e do iOS.
SoundPlayer createPlatformSoundPlayer() => AudioSoundPlayer();

/// Toca os sons com o pacote audioplayers, num modo de baixa latência para
/// acompanhar os passos rápidos das peças.
class AudioSoundPlayer implements SoundPlayer {
  AudioSoundPlayer();

  final Map<SoundEffect, Future<AudioPool>> _pools = {};

  Future<AudioPool> _pool(SoundEffect effect) => _pools.putIfAbsent(
    effect,
    () => AudioPool.createFromAsset(
      path: 'sounds/${effect.name}.wav',
      maxPlayers: effect == SoundEffect.step ? 3 : 2,
      playerMode: PlayerMode.lowLatency,
    ),
  );

  @override
  Future<void> preload() async {
    for (final effect in SoundEffect.values) {
      try {
        await _pool(effect);
      } on Object {
        _pools.remove(effect);
      }
    }
  }

  @override
  void play(SoundEffect effect) {
    // Som é enfeite: se falhar (ex.: navegador sem permissão de áudio),
    // o jogo segue em silêncio.
    _pool(effect).then((pool) => pool.start()).catchError((Object _) {
      _pools.remove(effect);
      return () async {};
    });
  }
}
