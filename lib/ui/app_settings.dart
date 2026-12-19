import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../storage/key_value_store.dart';
import 'style/board_style.dart';

/// Preferências do app, salvas no aparelho.
///
/// O volume da música e o dos efeitos vão de 0 (mudo) a [maxVolume].
class AppSettings extends ChangeNotifier {
  AppSettings(this._store)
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
      _boardStyle = _availableStyle(_store.read(_styleKey)),
      _language =
          AppLanguage.values.asNameMap()[_store.read(_languageKey)] ??
          AppLanguage.system;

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

  static BoardStyleId _availableStyle(String? name) {
    final id = BoardStyleId.values.asNameMap()[name];
    return id != null && id.available ? id : BoardStyleId.classic;
  }

  static const _themeKey = 'ludo.themeMode';
  static const _musicKey = 'ludo.music';
  static const _soundsKey = 'ludo.sounds';
  static const _musicVolumeKey = 'ludo.musicVolume';
  static const _soundVolumeKey = 'ludo.soundVolume';
  static const _styleKey = 'ludo.boardStyle';
  static const _languageKey = 'ludo.language';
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

  BoardStyleId _boardStyle;

  /// Estilo do tabuleiro. Só aceita os que já estão prontos.
  BoardStyleId get boardStyle => _boardStyle;
  set boardStyle(BoardStyleId id) {
    if (id == _boardStyle || !id.available) return;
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
