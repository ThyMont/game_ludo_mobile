import 'package:material_ui/material_ui.dart';

import '../app_invite/app_invite.dart';
import '../audio/sound_effects.dart';
import '../game/saved_game.dart';
import '../play_games/play_games_service.dart';
import '../online/invites.dart';
import '../online/server_watch.dart';
import '../progress/profile.dart';
import '../progress/progress.dart';
import '../storage/key_value_store.dart';
import 'app_settings.dart';

/// Disponibiliza as preferências e a partida salva para as telas.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.settings,
    required this.saves,
    required this.sounds,
    this.progress,
    this.profile,
    this.store,
    this.server,
    this.version,
    this.playGames,
    this.build,
    this.invites,
    this.appInvite,
    required super.child,
  });

  final AppSettings settings;
  final GameSaves saves;
  final SoundEffects sounds;

  /// Pontuação e níveis (null nas telas isoladas dos testes).
  final ProgressStore? progress;

  /// Perfil de quem joga neste aparelho (null nas telas isoladas dos testes).
  final ProfileStore? profile;

  /// Armazenamento do aparelho (para o modo online guardar a sala).
  final KeyValueStore? store;

  /// Situação do servidor online (null: não confere, ex.: testes).
  final ServerWatch? server;

  /// Versão do pacote instalado (null: não deu para ler, ou testes).
  final String? version;

  /// Google Play Games (null onde não existe: web, iPhone, V-Ludo Dev).
  final PlayGamesService? playGames;

  /// Número do build instalado (null: não deu para ler, ou testes).
  final int? build;

  /// Convite que chegou por um link (null nas telas isoladas dos testes).
  final Invites? invites;

  /// Convite para baixar o app, no navegador do Android (null: não há).
  final AppInvite? appInvite;

  static AppScope of(BuildContext context) => maybeOf(context)!;

  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();

  /// Sem acompanhar mudanças: serve também no `initState` e fora do build.
  static AppScope? peek(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>();

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      settings != oldWidget.settings ||
      saves != oldWidget.saves ||
      sounds != oldWidget.sounds ||
      progress != oldWidget.progress ||
      profile != oldWidget.profile ||
      server != oldWidget.server ||
      version != oldWidget.version ||
      build != oldWidget.build ||
      invites != oldWidget.invites ||
      appInvite != oldWidget.appInvite;
}
