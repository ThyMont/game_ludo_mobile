import 'package:flutter/foundation.dart';

import '../ui/app_settings.dart';
import '../ui/style/board_style.dart';
import 'sound_effects.dart' show volumeGain;

/// Quem toca a música de fundo em loop. Separado para os testes usarem um
/// que não toca nada.
abstract interface class MusicPlayer {
  /// Toca a música de [style] em loop com [volume] de 0 a 1. Se já estiver
  /// tocando a mesma, só ajusta o volume.
  void play(BoardStyleId style, double volume);

  void setVolume(double volume);

  void stop();

  /// Pausa e retoma (o app saiu da tela e voltou).
  void pause();
  void resume();
}

/// Não toca nada (testes e plataformas sem áudio).
class SilentMusicPlayer implements MusicPlayer {
  const SilentMusicPlayer();

  @override
  void play(BoardStyleId style, double volume) {}
  @override
  void setVolume(double volume) {}
  @override
  void stop() {}
  @override
  void pause() {}
  @override
  void resume() {}
}

/// Caminho da música de [style], dentro de `assets/`. No Android é Vorbis, que
/// repete sem silêncio na emenda; no navegador e no iOS é MP3, porque o Safari
/// de iPhones antigos não toca Vorbis. Os arquivos são feitos por
/// `tool/music/compress_music.py`.
String musicAsset(BoardStyleId style) =>
    kIsWeb || defaultTargetPlatform == TargetPlatform.iOS
    ? 'music/mp3/${style.name}.mp3'
    : 'music/${style.name}.ogg';

/// Os MP3 têm, antes da música, os últimos [musicLoopLead] segundos dela e,
/// depois, os primeiros. Assim um trecho de [musicLoopSeconds] emenda sem
/// falha mesmo que o navegador deixe o silêncio que o MP3 põe no começo.
const musicLoopLead = 0.2;

/// Amostras por segundo das músicas.
const musicSampleRate = 22050;

/// Duração exata de uma volta da música de [style].
double musicLoopSeconds(BoardStyleId style) =>
    musicLoopSamples(style) / musicSampleRate;

/// Amostras de uma volta da música de [style].
int musicLoopSamples(BoardStyleId style) => switch (style) {
  BoardStyleId.classic => 814154,
  BoardStyleId.wood => 920348,
  BoardStyleId.neon => 756000,
  BoardStyleId.candy => 705600,
  BoardStyleId.elements => 882000,
  BoardStyleId.dogs => 756000,
};

/// A música no máximo fica um pouco abaixo dos efeitos, para não cobrir os
/// sons do jogo.
const musicCeiling = 0.6;

/// Mantém a música de acordo com as configurações: a do estilo escolhido,
/// no volume escolhido, e nenhuma no zero.
class GameMusic {
  GameMusic(this._settings, [this._player = const SilentMusicPlayer()]) {
    _settings.addListener(_sync);
    _sync();
  }

  final AppSettings _settings;
  final MusicPlayer _player;
  bool _playing = false;
  bool _hidden = false;

  double get _gain => volumeGain(_settings.musicVolume) * musicCeiling;

  void _sync() {
    if (!_settings.music) {
      if (_playing) _player.stop();
      _playing = false;
      return;
    }
    if (_hidden) return;
    _player.play(_settings.boardStyle, _gain);
    _playing = true;
  }

  /// O app saiu da tela: a música para até ele voltar.
  void hide() {
    _hidden = true;
    if (_playing) _player.pause();
  }

  void show() {
    _hidden = false;
    if (_playing) {
      _player.resume();
    } else {
      _sync();
    }
  }

  void dispose() {
    _settings.removeListener(_sync);
    _player.stop();
  }
}
