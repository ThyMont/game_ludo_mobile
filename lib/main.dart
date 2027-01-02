import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_info.dart';
import 'app_invite/app_invite.dart';
import 'app_invite/platform_app_invite.dart';
import 'app_version.dart';
import 'audio/music.dart';
import 'audio/platform_sound_player.dart';
import 'audio/sound_effects.dart';
import 'game/saved_game.dart';
import 'l10n/strings.dart';
import 'online/invites.dart';
import 'online/online_client.dart';
import 'play_games/play_games_api.dart';
import 'play_games/play_games_ids.dart';
import 'play_games/play_games_service.dart';
import 'online/server_watch.dart';
import 'progress/profile.dart';
import 'progress/progress.dart';
import 'storage/key_value_store.dart';
import 'test_environment.dart';
import 'ui/app_scope.dart';
import 'ui/app_settings.dart';
import 'ui/style/style_colors.dart';
import 'ui/colors.dart';
import 'ui/fonts.dart';
import 'ui/first_color_screen.dart';
import 'ui/home_screen.dart';
import 'ui/splash_screen.dart';
import 'ui/tablet_zoom.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Já aqui: com o app recém-aberto, um link pode chegar antes da tela.
  final invites = Invites(Invites.codeIn(_openedLink()))..listen();
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('assets/fonts/Fredoka-OFL.txt');
    yield LicenseEntryWithLineBreaks(['Fredoka'], ofl);
    final nunito = await rootBundle.loadString('assets/fonts/Nunito-OFL.txt');
    yield LicenseEntryWithLineBreaks(['Nunito'], nunito);
  });
  final (store, version, build) = await (
    _openStore(),
    readAppVersion(),
    readAppBuild(),
  ).wait;
  // Antes do primeiro quadro, para a abertura já aparecer na posição certa.
  final rotation = AppSettings(store).rotation;
  await SystemChrome.setPreferredOrientations(rotation.orientations);
  // Os sons do estilo escolhido carregam enquanto a abertura aparece.
  runApp(
    LudoApp(
      store: store,
      version: version,
      build: build,
      soundPlayer: createPlatformSoundPlayer(),
      musicPlayer: createPlatformMusicPlayer(),
      showSplash: true,
      playGames: createPlayGamesApi(),
      serverProbe: (url) => probeServer(url, build: build),
      invites: invites,
      testEnvironment: isTestEnvironment,
      appInvite: createAppInvite(),
    ),
  );
}

/// Link que abriu o app: no navegador, o endereço da página; no celular, o
/// que o Android entregou (`/` quando foi pelo ícone).
Uri _openedLink() => kIsWeb
    ? Uri.base
    : Uri.tryParse(PlatformDispatcher.instance.defaultRouteName) ?? Uri();

/// Armazenamento do aparelho; se não estiver disponível (ex.: navegador que
/// bloqueia o localStorage), o app funciona sem salvar.
Future<KeyValueStore> _openStore() async {
  try {
    return await SharedPrefsStore.open();
  } on Object {
    return MemoryStore();
  }
}

class LudoApp extends StatefulWidget {
  const LudoApp({
    super.key,
    this.store,
    this.soundPlayer,
    this.musicPlayer,
    this.showSplash = false,
    this.serverProbe,
    this.version,
    this.playGames,
    this.build,
    this.phase = AppInfo.phase,
    this.invites,
    this.testEnvironment = false,
    this.appInvite,
  });

  /// Mostra a faixa "Ambiente de testes" em todas as telas.
  final bool testEnvironment;

  /// Convite para baixar o app, no navegador do Android.
  final AppInvite? appInvite;

  /// Convites que chegam por link. Sem ele, a tela cria o seu.
  final Invites? invites;

  /// Versão do pacote instalado. Sem ela, as telas não mostram a versão.
  final String? version;

  /// Google Play Games. Sem ele, o app não fala do assunto.
  final PlayGamesApi? playGames;

  /// Número do build instalado, que o servidor confere.
  final int? build;

  /// Beta ou lançamento (os testes conferem os dois).
  final ReleasePhase phase;

  /// Confere se o servidor online responde e se aceita esta versão, para a
  /// tela inicial avisar quando não. Sem ele (testes), não confere.
  final Future<ServerCheck> Function(String url)? serverProbe;

  /// Abre com a animação do mascote e, na primeira vez, a escolha da cor do
  /// peão, antes da tela inicial.
  final bool showSplash;

  /// Onde ficam o tema e a partida salva. Sem ele, guarda só na memória.
  final KeyValueStore? store;

  /// Quem toca os efeitos sonoros. Sem ele, o app fica em silêncio.
  final SoundPlayer? soundPlayer;

  /// Quem toca a música de fundo. Sem ele, não há música.
  final MusicPlayer? musicPlayer;

  @override
  State<LudoApp> createState() => _LudoAppState();
}

class _LudoAppState extends State<LudoApp> {
  late final Invites _invites = widget.invites ?? Invites();
  late final KeyValueStore _store = widget.store ?? MemoryStore();
  late final AppSettings _settings = AppSettings(_store, phase: widget.phase);
  late final GameSaves _saves = GameSaves(_store);
  late final ProgressStore _progress = ProgressStore(_store);
  late final ProfileStore _profile = ProfileStore(_store);
  late final PlayGamesService? _playGames = switch (widget.playGames) {
    final api? => PlayGamesService(
      api: api,
      ids: playGamesAchievementIds,
      store: _store,
      progress: _progress,
      profile: _profile,
    ),
    null => null,
  };
  late final ServerWatch? _server = switch (widget.serverProbe) {
    final probe? => ServerWatch(() => probe(OnlineConfig.read(_store))),
    null => null,
  };
  late final GameMusic _music = GameMusic(
    _settings,
    widget.musicPlayer ?? const SilentMusicPlayer(),
  );

  /// A música para quando o app sai da tela e volta junto com ele. Na volta,
  /// confere o servidor: a pessoa pode ter ficado dias sem fechar o app.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: () => _music.hide(),
    onShow: () {
      _music.show();
      unawaited(_server?.check());
    },
  );

  @override
  void initState() {
    super.initState();
    _invites.listen();
    _music;
    _lifecycle;
    unawaited(_playGames?.start());
    unawaited(_server?.check());
    _rotation = _settings.rotation;
    _settings.addListener(_applyRotation);
  }

  late ScreenRotation _rotation;

  void _applyRotation() {
    if (_settings.rotation == _rotation) return;
    _rotation = _settings.rotation;
    SystemChrome.setPreferredOrientations(_rotation.orientations);
  }

  bool? _barHidden;

  /// Deitada, some a barra de status (hora, bateria), que tomaria altura do
  /// tabuleiro; os botões de navegação do Android continuam.
  void _applyStatusBar(bool landscape) {
    if (landscape == _barHidden) return;
    _barHidden = landscape;
    if (landscape) {
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: [SystemUiOverlay.bottom],
      );
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  late final SoundEffects _sounds = SoundEffects(
    _settings,
    widget.soundPlayer ?? const SilentSoundPlayer(),
  );

  static ThemeData _theme(LudoPalette palette) {
    final base = ThemeData(
      brightness: palette.brightness,
      colorSchemeSeed: Colors.indigo,
      scaffoldBackgroundColor: palette.background,
      fontFamily: AppFonts.body,
      extensions: [palette],
    );
    // Títulos e botões na fonte do logo; o resto em Nunito.
    TextStyle? title(TextStyle? s) => s?.copyWith(fontFamily: AppFonts.title);
    final t = base.textTheme;
    return base.copyWith(
      textTheme: t.copyWith(
        displayLarge: title(t.displayLarge),
        displayMedium: title(t.displayMedium),
        displaySmall: title(t.displaySmall),
        headlineLarge: title(t.headlineLarge),
        headlineMedium: title(t.headlineMedium),
        headlineSmall: title(t.headlineSmall),
        titleLarge: title(t.titleLarge),
        labelLarge: title(t.labelLarge),
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _server?.dispose();
    _music.dispose();
    _sounds.dispose();
    _playGames?.dispose();
    _profile.dispose();
    _settings.dispose();
    if (widget.invites == null) _invites.dispose();
    super.dispose();
  }

  Route<void> get _firstRoute => MaterialPageRoute<void>(
    settings: const RouteSettings(name: Navigator.defaultRouteName),
    builder: (_) => widget.showSplash
        ? const SplashScreen(next: FirstScreen())
        : const HomeScreen(),
  );

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: _settings,
      saves: _saves,
      sounds: _sounds,
      progress: _progress,
      profile: _profile,
      store: _store,
      server: _server,
      version: widget.version,
      playGames: _playGames,
      build: widget.build,
      invites: _invites,
      appInvite: widget.appInvite,
      child: ListenableBuilder(
        listenable: _settings,
        builder: (context, _) => MaterialApp(
          title: AppInfo.name,
          debugShowCheckedModeBanner: false,
          theme: _theme(LudoPalette.light),
          darkTheme: _theme(LudoPalette.dark),
          themeMode: _settings.themeMode,
          // Ícones das barras do sistema acompanham o tema.
          builder: (context, child) => TabletZoom(
            builder: (context, media) {
              final palette = context.palette;
              _applyStatusBar(media.orientation == Orientation.landscape);
              final scale = _settings.textSize.scale(
                screen: media.size,
                system: media.textScaler.scale(14) / 14,
              );
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value:
                    (palette.isDark
                            ? SystemUiOverlayStyle.light
                            : SystemUiOverlayStyle.dark)
                        .copyWith(
                          statusBarColor: Colors.transparent,
                          systemNavigationBarColor: palette.background,
                        ),
                child: MediaQuery(
                  data: media.copyWith(textScaler: TextScaler.linear(scale)),
                  child: StringsScope(
                    strings: _settings.language.strings,
                    child: BoardStyleScope(
                      settings: _settings,
                      child: widget.testEnvironment
                          ? TestEnvironmentFrame(child: child!)
                          : child!,
                    ),
                  ),
                ),
              );
            },
          ),
          // Aberto por um convite, a rota inicial é o link dele: a primeira
          // tela é a mesma, e o convite segue por [Invites].
          onGenerateInitialRoutes: (_) => [_firstRoute],
          onGenerateRoute: (_) => _firstRoute,
        ),
      ),
    );
  }
}
