import 'package:audioplayers/audioplayers.dart';

import '../ui/style/board_style.dart';
import 'music.dart';
import 'sound_effects.dart';

/// Cria o tocador de sons do Android e do iOS.
SoundPlayer createPlatformSoundPlayer() => AudioSoundPlayer();

/// Cria o tocador de música do Android e do iOS.
MusicPlayer createPlatformMusicPlayer() => AudioMusicPlayer();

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
  void play(SoundEffect effect, BoardStyleId style, double volume) {
    // Som é enfeite: se falhar (ex.: navegador sem permissão de áudio),
    // o jogo segue em silêncio.
    _pool(effect, style).then((pool) => pool.start(volume: volume)).catchError((
      Object _,
    ) {
      _pools.remove(soundAsset(effect, style));
      return () async {};
    });
  }
}

/// Toca a música em loop com o audioplayers.
class AudioMusicPlayer implements MusicPlayer {
  AudioMusicPlayer();

  final AudioPlayer _player = AudioPlayer();
  BoardStyleId? _current;
  bool _paused = false;

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } on Object {
      // Música é enfeite: se falhar, o jogo segue em silêncio.
    }
  }

  @override
  void play(BoardStyleId style, double volume) {
    _paused = false;
    if (_current == style) {
      _safe(() async {
        await _player.setVolume(volume);
        if (_player.state != PlayerState.playing) await _player.resume();
      });
      return;
    }
    _current = style;
    _safe(() async {
      await _player.stop();
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.play(AssetSource(musicAsset(style)), volume: volume);
    });
  }

  @override
  void setVolume(double volume) => _safe(() => _player.setVolume(volume));

  @override
  void stop() {
    _current = null;
    _safe(_player.stop);
  }

  @override
  void pause() {
    if (_current == null || _paused) return;
    _paused = true;
    _safe(_player.pause);
  }

  @override
  void resume() {
    if (_current == null || !_paused) return;
    _paused = false;
    _safe(_player.resume);
  }
}
