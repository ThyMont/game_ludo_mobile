import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../l10n/strings.dart';
import '../storage/key_value_store.dart';
import 'style/board_style.dart';

/// Preferências do app, salvas no aparelho.
///
/// O volume da música e o dos efeitos vão de 0 (mudo) a [maxVolume].
class AppSettings extends ChangeNotifier {
  AppSettings(this._store, {this.phase = AppInfo.phase})
    : _themeMode =
          ThemeMode.values.asNameMap()[_store.read(_themeKey)] ??
          ThemeMode.system,
      _musicVolume = _readVolume(
        _store,
        _musicVolumeKey,
        _musicKey,
        defaultMusicVolume,
      ),
      _soundVolume = _readVolume(
        _store,
        _soundVolumeKey,
        _soundsKey,
        defaultSoundVolume,
      ),
      _boardStyle =
          BoardStyleId.values.asNameMap()[_store.read(_styleKey)] ??
          BoardStyleId.classic,
      isTester =
          phase == ReleasePhase.beta || _store.read(_testerKey) == 'true',
      _language =
          AppLanguage.values.asNameMap()[_store.read(_languageKey)] ??
          AppLanguage.system,
      _textSize =
          TextSize.values.asNameMap()[_store.read(_textSizeKey)] ??
          TextSize.medium,
      _rotation =
          ScreenRotation.values.asNameMap()[_store.read(_rotationKey)] ??
          ScreenRotation.auto,
      _vibration = _store.read(_vibrationKey) != 'false' {
    if (phase == ReleasePhase.beta && _store.read(_testerKey) != 'true') {
      _store.write(_testerKey, 'true');
    }
  }

  static const maxVolume = 10;
  static const defaultMusicVolume = 5;
  static const defaultSoundVolume = 8;

  /// Lê o volume salvo; quem só tinha a chave antiga (liga/desliga) fica
  /// mudo se tinha desligado.
  static int _readVolume(
    KeyValueStore store,
    String key,
    String oldKey,
    int fallback,
  ) {
    final saved = int.tryParse(store.read(key) ?? '');
    if (saved != null) return saved.clamp(0, maxVolume);
    return store.read(oldKey) == 'false' ? 0 : fallback;
  }

  static const _themeKey = 'ludo.themeMode';
  static const _musicKey = 'ludo.music';
  static const _soundsKey = 'ludo.sounds';
  static const _musicVolumeKey = 'ludo.musicVolume';
  static const _soundVolumeKey = 'ludo.soundVolume';
  static const _styleKey = 'ludo.boardStyle';

  /// Marca de quem participou do beta. Fica só no aparelho; não mudar o
  /// nome, porque a versão de lançamento procura por ela.
  static const _testerKey = 'ludo.betaTester';
  static const _languageKey = 'ludo.language';
  static const _textSizeKey = 'ludo.textSize';
  static const _rotationKey = 'ludo.rotation';
  static const _vibrationKey = 'ludo.vibration';
  final KeyValueStore _store;

  ThemeMode _themeMode;
  ThemeMode get themeMode => _themeMode;

  set themeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    _store.write(_themeKey, mode.name);
  }

  int _musicVolume;

  /// Volume da música, de 0 (sem música) a [maxVolume].
  int get musicVolume => _musicVolume;
  set musicVolume(int volume) {
    final v = volume.clamp(0, maxVolume);
    if (v == _musicVolume) return;
    _musicVolume = v;
    notifyListeners();
    _store.write(_musicVolumeKey, '$v');
  }

  bool get music => _musicVolume > 0;

  final ReleasePhase phase;

  /// Participou do beta (ou está nele): fica com os temas especiais.
  final bool isTester;

  /// O tema pode ser usado neste aparelho; senão, aparece com cadeado.
  bool canUse(BoardStyleId id) => !id.special || isTester;

  BoardStyleId _boardStyle;

  /// Estilo do tabuleiro. Só aceita os liberados.
  BoardStyleId get boardStyle =>
      canUse(_boardStyle) ? _boardStyle : BoardStyleId.classic;
  set boardStyle(BoardStyleId id) {
    if (id == _boardStyle || !canUse(id)) return;
    _boardStyle = id;
    notifyListeners();
    _store.write(_styleKey, id.name);
  }

  AppLanguage _language;

  /// Idioma dos textos. [AppLanguage.system] segue o celular.
  AppLanguage get language => _language;
  set language(AppLanguage value) {
    if (value == _language) return;
    _language = value;
    notifyListeners();
    _store.write(_languageKey, value.name);
  }

  TextSize _textSize;

  /// Tamanho dos textos escolhido pela pessoa.
  TextSize get textSize => _textSize;
  set textSize(TextSize value) {
    if (value == _textSize) return;
    _textSize = value;
    notifyListeners();
    _store.write(_textSizeKey, value.name);
  }

  ScreenRotation _rotation;

  /// Se a tela gira com o celular ou fica sempre deitada ou em pé.
  ScreenRotation get rotation => _rotation;
  set rotation(ScreenRotation value) {
    if (value == _rotation) return;
    _rotation = value;
    notifyListeners();
    _store.write(_rotationKey, value.name);
  }

  bool _vibration;

  /// Vibração leve durante a partida (veja haptics.dart).
  bool get vibration => _vibration;
  set vibration(bool value) {
    if (value == _vibration) return;
    _vibration = value;
    notifyListeners();
    _store.write(_vibrationKey, '$value');
  }

  int _soundVolume;

  /// Volume dos efeitos sonoros, de 0 (sem efeitos) a [maxVolume].
  int get soundVolume => _soundVolume;
  set soundVolume(int volume) {
    final v = volume.clamp(0, maxVolume);
    if (v == _soundVolume) return;
    _soundVolume = v;
    notifyListeners();
    _store.write(_soundVolumeKey, '$v');
  }

  bool get sounds => _soundVolume > 0;

  /// Liga (no volume padrão) ou desliga os efeitos.
  set sounds(bool on) => soundVolume = on ? defaultSoundVolume : 0;
}

extension ThemeModeLabel on ThemeMode {
  IconData get icon => switch (this) {
    ThemeMode.system => Icons.brightness_auto,
    ThemeMode.light => Icons.light_mode,
    ThemeMode.dark => Icons.dark_mode,
  };
}

/// Rotação da tela escolhida nas Configurações.
enum ScreenRotation {
  /// O celular decide, conforme a posição dele (e a trava de rotação do
  /// sistema).
  auto(Icons.screen_rotation, [
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]),
  landscape(Icons.stay_current_landscape, [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]),
  portrait(Icons.stay_current_portrait, [DeviceOrientation.portraitUp]);

  const ScreenRotation(this.icon, this.orientations);

  final IconData icon;
  final List<DeviceOrientation> orientations;
}

/// Os 3 tamanhos de texto das Configurações.
enum TextSize {
  small(0.9),
  medium(1.0),
  large(1.2);

  const TextSize(this.factor);

  /// Quanto o texto cresce em relação ao médio.
  final double factor;

  /// Escala final dos textos: a do celular (acessibilidade), a escolhida
  /// aqui e a do tamanho da tela. Celulares pequenos ficam um pouco menores,
  /// celulares grandes e tablets um pouco maiores.
  double scale({required Size screen, double system = 1}) {
    final byScreen = (screen.shortestSide / referenceWidth).clamp(0.9, 1.3);
    return (system * factor * byScreen).clamp(0.8, 2.0);
  }

  /// Largura (em dp) de um celular comum, onde o médio fica em 100%.
  static const referenceWidth = 392.0;
}
