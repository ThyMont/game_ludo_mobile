import 'package:material_ui/material_ui.dart';

import '../audio/sound_effects.dart';
import '../game/saved_game.dart';
import '../progress/progress.dart';
import 'app_settings.dart';

/// Disponibiliza as preferências e a partida salva para as telas.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.settings,
    required this.saves,
    required this.sounds,
    this.progress,
    required super.child,
  });

  final AppSettings settings;
  final GameSaves saves;
  final SoundEffects sounds;

  /// Pontuação e níveis (null nas telas isoladas dos testes).
  final ProgressStore? progress;

  static AppScope of(BuildContext context) => maybeOf(context)!;

  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      settings != oldWidget.settings ||
      saves != oldWidget.saves ||
      sounds != oldWidget.sounds ||
      progress != oldWidget.progress;
}
