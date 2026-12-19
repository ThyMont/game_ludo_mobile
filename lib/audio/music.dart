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

/// Caminho da música de [style], dentro de `assets/`.
String musicAsset(BoardStyleId style) => 'music/${style.name}.wav';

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
