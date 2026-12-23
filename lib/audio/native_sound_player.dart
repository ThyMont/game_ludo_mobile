import 'dart:async';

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
///
/// Não usa o `AudioPool` do pacote: no modo de baixa latência ele nunca
/// devolve os tocadores, então cada passo criava um novo que continuava
/// perguntando a posição do som ao Android a cada quadro. Depois de algumas
/// centenas de sons o app travava.
class AudioSoundPlayer implements SoundPlayer {
  AudioSoundPlayer();

  final Map<String, Future<_Voices>> _voices = {};

  Future<_Voices> _voicesOf(SoundEffect effect, BoardStyleId style) {
    final asset = soundAsset(effect, style);
    return _voices.putIfAbsent(
      asset,
      () => _Voices.load(asset, effect == SoundEffect.step ? 3 : 2),
    );
  }

  @override
  Future<void> preload(BoardStyleId style) async {
    for (final effect in SoundEffect.values) {
      try {
        await _voicesOf(effect, style);
      } on Object {
        _voices.remove(soundAsset(effect, style));
      }
    }
  }

  @override
  void play(SoundEffect effect, BoardStyleId style, double volume) =>
      unawaited(_play(effect, style, volume));

  Future<void> _play(
    SoundEffect effect,
    BoardStyleId style,
    double volume,
  ) async {
    final _Voices voices;
    try {
      voices = await _voicesOf(effect, style);
    } on Object {
      // Som é enfeite: se não carregar, o jogo segue em silêncio e tenta de
      // novo na próxima vez.
      _voices.remove(soundAsset(effect, style));
      return;
    }
    await voices.play(volume);
  }
}

/// Os tocadores de um som: um número fixo deles, usados em rodízio, para o
/// mesmo som poder se sobrepor sem criar tocadores novos.
class _Voices {
  _Voices._(this._players);

  final List<AudioPlayer> _players;
  final Set<AudioPlayer> _busy = {};
  int _next = 0;

  static Future<_Voices> load(String asset, int count) async {
    final players = <AudioPlayer>[];
    try {
      for (var i = 0; i < count; i++) {
        final player = _newPlayer();
        players.add(player);
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setAudioContext(_effectsContext);
        await player.setSource(AssetSource(asset));
        await player.setReleaseMode(ReleaseMode.stop);
      }
    } on Object {
      for (final player in players) {
        unawaited(player.dispose().then((_) {}, onError: (Object _) {}));
      }
      rethrow;
    }
    return _Voices._(players);
  }

  Future<void> play(double volume) async {
    final player = _players[_next];
    // A parte nativa ainda não respondeu ao pedido anterior: melhor perder
    // um som do que acumular pedidos.
    if (!_busy.add(player)) return;
    _next = (_next + 1) % _players.length;
    try {
      await player.stop(); // volta ao começo, tenha terminado ou não
      await player.setVolume(volume);
      await player.resume();
    } on Object {
      // Som é enfeite: se falhar, o jogo segue em silêncio.
    } finally {
      _busy.remove(player);
    }
  }
}

/// Os efeitos não pedem a vez no áudio do aparelho: cada passo pediria de
/// novo e poderia calar a música.
final _effectsContext = AudioContext(
  android: const AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
);

/// Um tocador que não acompanha a posição do som. O padrão do pacote
/// pergunta à parte nativa a cada quadro, e o jogo não usa essa informação.
AudioPlayer _newPlayer() => AudioPlayer()..positionUpdater = null;

/// Toca a música em loop com o audioplayers.
class AudioMusicPlayer implements MusicPlayer {
  AudioMusicPlayer();

  final AudioPlayer _player = _newPlayer();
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
