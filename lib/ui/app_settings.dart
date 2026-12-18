import 'package:material_ui/material_ui.dart';

import '../storage/key_value_store.dart';
import 'style/board_style.dart';

/// Preferências do app, salvas no aparelho.
///
/// Música e efeitos sonoros já ficam guardados, para quando o jogo tiver sons.
class AppSettings extends ChangeNotifier {
  AppSettings(this._store)
    : _themeMode =
          ThemeMode.values.asNameMap()[_store.read(_themeKey)] ??
          ThemeMode.system,
      _music = _store.read(_musicKey) != 'false',
      _sounds = _store.read(_soundsKey) != 'false',
      _boardStyle = _availableStyle(_store.read(_styleKey));

  static BoardStyleId _availableStyle(String? name) {
    final id = BoardStyleId.values.asNameMap()[name];
    return id != null && id.available ? id : BoardStyleId.classic;
  }

  static const _themeKey = 'ludo.themeMode';
  static const _musicKey = 'ludo.music';
  static const _soundsKey = 'ludo.sounds';
  static const _styleKey = 'ludo.boardStyle';
  final KeyValueStore _store;

  ThemeMode _themeMode;
  ThemeMode get themeMode => _themeMode;

  set themeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    _store.write(_themeKey, mode.name);
  }

  bool _music;
  bool get music => _music;
  set music(bool on) {
    if (on == _music) return;
    _music = on;
    notifyListeners();
    _store.write(_musicKey, '$on');
  }

  BoardStyleId _boardStyle;

  /// Estilo do tabuleiro. Só aceita os que já estão prontos.
  BoardStyleId get boardStyle => _boardStyle;
  set boardStyle(BoardStyleId id) {
    if (id == _boardStyle || !id.available) return;
    _boardStyle = id;
    notifyListeners();
    _store.write(_styleKey, id.name);
  }

  bool _sounds;
  bool get sounds => _sounds;
  set sounds(bool on) {
    if (on == _sounds) return;
    _sounds = on;
    notifyListeners();
    _store.write(_soundsKey, '$on');
  }
}

extension ThemeModeLabel on ThemeMode {
  String get label => switch (this) {
    ThemeMode.system => 'Sistema',
    ThemeMode.light => 'Claro',
    ThemeMode.dark => 'Escuro',
  };

  IconData get icon => switch (this) {
    ThemeMode.system => Icons.brightness_auto,
    ThemeMode.light => Icons.light_mode,
    ThemeMode.dark => Icons.dark_mode,
  };
}
