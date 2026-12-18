import 'package:material_ui/material_ui.dart';

import '../storage/key_value_store.dart';

/// Preferências do app (por enquanto, só o tema), salvas no aparelho.
class AppSettings extends ChangeNotifier {
  AppSettings(this._store)
    : _themeMode =
          ThemeMode.values.asNameMap()[_store.read(_themeKey)] ??
          ThemeMode.system;

  static const _themeKey = 'ludo.themeMode';
  final KeyValueStore _store;

  ThemeMode _themeMode;
  ThemeMode get themeMode => _themeMode;

  set themeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    _store.write(_themeKey, mode.name);
  }

  /// Sistema → Claro → Escuro → Sistema.
  void cycleTheme() => themeMode =
      ThemeMode.values[(themeMode.index + 1) % ThemeMode.values.length];
}

extension ThemeModeLabel on ThemeMode {
  String get label => switch (this) {
    ThemeMode.system => 'Automático',
    ThemeMode.light => 'Claro',
    ThemeMode.dark => 'Escuro',
  };

  IconData get icon => switch (this) {
    ThemeMode.system => Icons.brightness_auto,
    ThemeMode.light => Icons.light_mode,
    ThemeMode.dark => Icons.dark_mode,
  };
}
