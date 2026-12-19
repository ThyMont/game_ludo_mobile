import 'dart:math' as math;

import '../ui/app_settings.dart';
import '../ui/style/board_style.dart';

/// Sons curtos do jogo. Cada estilo tem os seus: o Clássico em
/// `assets/sounds/<nome>.wav` e os outros em `assets/sounds/<estilo>/<nome>.wav`.
enum SoundEffect {
  /// A peça pousa numa casa.
  step,

  /// A peça sai da base.
  leave,

  /// Uma peça é capturada.
  capture,

  /// A peça chega ao centro.
  finish,

  /// O dado rolando.
  dice,
}

/// Quem toca os sons. Separado para os testes usarem um que não toca nada.
abstract interface class SoundPlayer {
  /// Toca [effect] de [style] com [volume] de 0 a 1.
  void play(SoundEffect effect, BoardStyleId style, double volume);

  /// Carrega os sons de [style] antes da primeira jogada.
  Future<void> preload(BoardStyleId style);
}

/// Volume de 0 a [AppSettings.maxVolume] convertido para o ganho do áudio.
/// A curva acompanha o ouvido: cada passo soa como a mesma diferença.
double volumeGain(int volume) => math
    .pow(volume.clamp(0, AppSettings.maxVolume) / AppSettings.maxVolume, 1.6)
    .toDouble();

/// Caminho do arquivo de [effect] no estilo [style], dentro de `assets/`.
String soundAsset(SoundEffect effect, BoardStyleId style) =>
    style == BoardStyleId.classic
    ? 'sounds/${effect.name}.wav'
    : 'sounds/${style.name}/${effect.name}.wav';

/// Não toca nada (testes e plataformas sem áudio).
class SilentSoundPlayer implements SoundPlayer {
  const SilentSoundPlayer();

  @override
  void play(SoundEffect effect, BoardStyleId style, double volume) {}

  @override
  Future<void> preload(BoardStyleId style) async {}
}

/// Toca os efeitos do estilo escolhido, no volume das configurações (no
/// zero, não toca). Ao trocar de estilo, já carrega os sons dele.
class SoundEffects {
  SoundEffects(this._settings, [this._player = const SilentSoundPlayer()])
    : _loaded = _settings.boardStyle {
    _player.preload(_loaded);
    _settings.addListener(_preloadStyle);
  }

  final AppSettings _settings;
  final SoundPlayer _player;
  BoardStyleId _loaded;

  void _preloadStyle() {
    if (_settings.boardStyle == _loaded) return;
    _loaded = _settings.boardStyle;
    _player.preload(_loaded);
  }

  void play(SoundEffect effect) {
    if (!_settings.sounds) return;
    _player.play(
      effect,
      _settings.boardStyle,
      volumeGain(_settings.soundVolume),
    );
  }

  void dispose() => _settings.removeListener(_preloadStyle);
}
