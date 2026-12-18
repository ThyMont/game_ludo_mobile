import '../ui/app_settings.dart';

/// Sons curtos do jogo. Os arquivos ficam em `assets/sounds/<nome>.wav`.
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
  void play(SoundEffect effect);

  /// Carrega os arquivos antes da primeira jogada.
  Future<void> preload();
}

/// Não toca nada (testes e plataformas sem áudio).
class SilentSoundPlayer implements SoundPlayer {
  const SilentSoundPlayer();

  @override
  void play(SoundEffect effect) {}

  @override
  Future<void> preload() async {}
}

/// Toca efeitos respeitando a chave "Efeitos sonoros" das configurações.
class SoundEffects {
  SoundEffects(this._settings, [this._player = const SilentSoundPlayer()]);

  final AppSettings _settings;
  final SoundPlayer _player;

  void play(SoundEffect effect) {
    if (_settings.sounds) _player.play(effect);
  }
}
