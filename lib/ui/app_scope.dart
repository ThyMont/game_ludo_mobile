import 'package:material_ui/material_ui.dart';

import '../game/saved_game.dart';
import 'app_settings.dart';

/// Disponibiliza as preferências e a partida salva para as telas.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.settings,
    required this.saves,
    required super.child,
  });

  final AppSettings settings;
  final GameSaves saves;

  static AppScope of(BuildContext context) => maybeOf(context)!;

  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      settings != oldWidget.settings || saves != oldWidget.saves;
}
