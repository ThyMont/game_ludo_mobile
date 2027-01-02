import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../engine.dart';
import '../l10n/nicknames.dart';
import '../l10n/strings.dart';
import '../online/invites.dart';
import '../online/online_client.dart';
import '../online/online_match.dart';
import '../online/online_strings.dart';
import '../online/pending_result.dart';
import '../progress/profile.dart';
import '../progress/progress.dart';
import '../storage/key_value_store.dart';
import 'app_scope.dart';
import 'colors.dart';
import 'fit_page.dart';
import 'fonts.dart';
import 'game_screen.dart';
import 'keep_awake.dart';
import 'profile_widgets.dart';
import 'style/style_backdrop.dart';
import 'style/style_colors.dart';
import 'update_notice.dart';

/// Modo online: partida rápida (4 jogadores) ou sala com amigos por código.
///
/// Se o app fechar no meio de uma partida, ao abrir esta tela de novo ela
/// volta sozinha para a partida (o lugar fica guardado no aparelho). Se a
/// pessoa saiu da partida com amigos de propósito, ela escolhe entre voltar
/// e desistir.
class OnlineScreen extends StatefulWidget {
  const OnlineScreen({super.key, this.client});

  /// Para testes: cliente já montado. Sem ele, a tela cria o seu.
  final OnlineClient? client;

  @override
  State<OnlineScreen> createState() => _OnlineScreenState();
}

class _OnlineScreenState extends State<OnlineScreen>
    with WidgetsBindingObserver {
  OnlineClient? _client;
  late KeyValueStore _store;
  bool _inGame = false;

  bool _forfeitRecorded = false;
  final _code = TextEditingController();

  OnlineClient get client => _client!;

  Invites? _invites;
  bool _askingName = false;

  /// Entra na sala do convite assim que der: conectado, com o nome já
  /// escolhido e sem outra sala no meio.
  void _useInvite() {
    final code = _invites?.code;
    if (!mounted || code == null || _askingName) return;
    if (client.status != OnlineStatus.online || client.updateRequired) return;
    final room = client.room;
    if (client.pausedMatch case final paused?) {
      // Saiu de uma partida: o convite dela é a volta; outro espera a escolha.
      if (paused.code != code) return;
      _invites!.clear();
      client.returnToMatch();
      return;
    }
    // Ainda voltando à sala guardada neste aparelho.
    if (room == null && client.savedSession != null && !_inGame) return;
    if (_inGame && room?.phase == 'finished') {
      // Só faltava sair do placar; ao voltar, o convite segue.
      final here = ModalRoute.of(context);
      Navigator.of(context).popUntil((route) => route == here);
      return;
    }
    _invites!.clear();
    if (room != null || _inGame || client.queueWaiting != null) {
      if (room?.code == code) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.s.online.inviteBusy)));
      return;
    }
    _code.text = code;
    final me = _me;
    client.joinRoom(code: code, name: me.name, avatar: me.avatar);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Esta tela continua viva por baixo da partida, então vale para as duas.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _client?.checkNow();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_client != null) return;
    _store = AppScope.maybeOf(context)?.store ?? MemoryStore();
    _invites = AppScope.maybeOf(context)?.invites?..addListener(_useInvite);
    _use(
      widget.client ??
          OnlineClient(
            url: OnlineConfig.read(_store),
            store: _store,
            preferredColor: () => _me.avatar,
            build: AppScope.maybeOf(context)?.build,
          ),
    );
    if (_store.read(_namedKey) == null &&
        AppScope.maybeOf(context)?.profile != null) {
      _askingName = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _askName());
    }
  }

  /// Já perguntou o nome na primeira vez no Online.
  static const _namedKey = 'ludo.online.named';

  /// Na primeira vez no Online, pergunta como a pessoa quer ser chamada, já
  /// com o apelido automático preenchido.
  Future<void> _askName() async {
    final profiles = AppScope.maybeOf(context)?.profile;
    if (!mounted || profiles == null) return;
    final s = context.s;
    final current = displayName(s, profiles.profile);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _AskNameDialog(initial: current),
    );
    unawaited(_store.write(_namedKey, '1'));
    _askingName = false;
    if (!mounted) return;
    if (name != null) _rename(profiles, name, current);
    _useInvite();
  }

  void _rename(ProfileStore profiles, String name, String current) {
    final auto = autoNickname(context.s.language, profiles.profile.id);
    final clean = name.trim();
    if (clean.isNotEmpty && clean != current) {
      profiles.update(nickname: clean == auto ? '' : clean);
      setState(() {});
    }
  }

  void _use(OnlineClient client) {
    _client = client..addListener(_onClient);
    unawaited(client.connect());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _invites
      ?..removeListener(_useInvite)
      ..clear();
    _client?.removeListener(_onClient);
    if (widget.client == null) _client?.dispose();
    _code.dispose();
    super.dispose();
  }

  ({String name, PlayerColor avatar}) get _me {
    final profile = AppScope.maybeOf(context)?.profile?.profile;
    final s = context.s;
    return (
      name: profile == null ? s.defaultPlayer : displayName(s, profile),
      avatar: profile?.avatar ?? PlayerColor.red,
    );
  }

  void _onClient() {
    if (!mounted) return;
    setState(() {});
    final room = client.room;
    final game = client.game;
    _recordPending();
    // Voltou a uma partida rápida que já tinha contado como derrota.
    if (client.error == 'forfeited' && !_forfeitRecorded) {
      _forfeitRecorded = true;
      AppScope.maybeOf(context)?.progress?.record(
        const MatchResult(
          players: 4,
          placement: 4,
          captures: 0,
          piecesHome: 0,
          resigned: true,
          online: true,
        ),
      );
    }
    _useInvite();
    if (_inGame || room == null || game == null) return;
    if (room.phase == 'finished' || game.state.isFinished) {
      // Partida que acabou enquanto o app estava fechado.
      client.finishRoom();
      return;
    }
    if (!room.waiting && !client.forfeited) unawaited(_openGame());
  }

  /// O app fechou depois do 1º lugar de uma partida, e ela acabou ou não dá
  /// mais para voltar: conta a colocação em vez de uma derrota.
  void _recordPending() {
    if (_inGame) return;
    final pending = PendingResult.read(_store);
    if (pending == null) return;
    var result = pending.result;
    final room = client.room;
    if (room == null) {
      if (client.savedSession != null) return; // ainda tentando voltar
    } else if (room.code == pending.room) {
      final state = client.game?.state;
      if (state == null || !state.isFinished) return; // a partida continua
      result = MatchResult.of(state, client.me!, online: true);
    }
    PendingResult.clear(_store);
    AppScope.maybeOf(context)?.progress?.record(result);
    if (client.error == 'forfeited') {
      client.error = null; // não foi derrota
      _forfeitRecorded = true;
    }
  }

  Future<void> _openGame() async {
    _inGame = true;
    final quick = client.room?.quick ?? false;
    final match = OnlineMatch(client);
    final exit = await Navigator.of(context).push<OnlineExit>(
      MaterialPageRoute(builder: (_) => GameScreen(online: match)),
    );
    match.dispose();
    _inGame = false;
    if (!mounted) return;
    if (exit == OnlineExit.leave) {
      if (!quick) {
        // Na sala com amigos o lugar fica guardado, e aqui a pessoa escolhe
        // entre voltar e desistir.
        client.pauseMatch();
        return;
      }
      Navigator.of(context).pop();
      return;
    }
    if (exit == OnlineExit.rematch) {
      final me = _me;
      client.rematch(name: me.name, avatar: me.avatar);
      return;
    }
    client.finishRoom();
    if (exit == OnlineExit.again && quick) _quick();
  }

  /// Desiste da partida com amigos: conta como derrota, sem pontos, e libera
  /// o menu para começar outra.
  void _giveUp(int players) {
    AppScope.maybeOf(context)?.progress?.record(
      MatchResult(
        players: players,
        placement: players,
        resigned: true,
        online: true,
      ),
    );
    client.giveUp();
  }

  void _quick() {
    final me = _me;
    client.quickMatch(name: me.name, avatar: me.avatar);
  }

  void _create() {
    final me = _me;
    client.createRoom(name: me.name, avatar: me.avatar);
  }

  void _join() {
    final code = _code.text.trim();
    if (code.isEmpty) return;
    final me = _me;
    client.joinRoom(code: code, name: me.name, avatar: me.avatar);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      body: StyleBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      s.online.title,
                      style: const TextStyle(
                        fontFamily: AppFonts.title,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: s.back,
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.chevron_left),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final body = KeepAwake(
                      // Esperando gente na sala ou na fila. A partida
                      // cuida da própria tela.
                      enabled:
                          !_inGame &&
                          (client.queueWaiting != null ||
                              (client.room?.waiting ?? false)),
                      child: _body(context),
                    );
                    if (isLandscape(context)) {
                      return FitPage(
                        minWidth: 700,
                        maxWidth: _inLobby ? 920 : 820,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                        child: body,
                      );
                    }
                    if (_inLobby) {
                      return FitPage(
                        minWidth: 320,
                        maxWidth: 480,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                        child: body,
                      );
                    }
                    // No meio da tela; se não couber, rola.
                    return LayoutBuilder(
                      builder: (context, c) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (c.maxHeight - 36).clamp(
                              0,
                              double.infinity,
                            ),
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: body,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Mostrando a sala de espera, que cabe inteira na tela, sem rolar.
  bool get _inLobby =>
      !client.updateRequired &&
      !client.rematching &&
      (client.room?.waiting ?? false);

  Widget _body(BuildContext context) {
    final room = client.room;
    final columns =
        (client.status == OnlineStatus.online || room != null) &&
        !(client.updateRequired && !_inGame) &&
        !client.rematching &&
        !client.returning &&
        client.pausedMatch == null &&
        (room?.waiting ?? (!_inGame && client.queueWaiting == null));
    if (columns || !isLandscape(context)) return _content(context);
    // Aviso ou espera: uma coluna só, no meio.
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: _content(context),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final o = context.s.online;
    final room = client.room;
    if (client.updateRequired && !_inGame) {
      return const UpdateNotice();
    }
    if (client.status != OnlineStatus.online && room == null) {
      return client.unreachable ? _unreachable(context) : _busy(o.connecting);
    }
    if (client.rematching) return _busy(o.preparingRematch);
    if (room != null && room.waiting) return _lobby(context, room);
    if (room != null || _inGame) return _busy(o.reconnecting);
    if (client.returning) return _busy(o.returning);
    if (client.pausedMatch case final paused?) {
      return _paused(context, paused.players);
    }
    if (client.queueWaiting != null) return _queue(context);
    return _menu(context);
  }

  Widget _busy(String text) => Padding(
    padding: EdgeInsets.only(top: isLandscape(context) ? 0 : 80),
    child: Column(
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 18),
        Text(text, textAlign: TextAlign.center),
      ],
    ),
  );

  /// Sem conexão com o servidor: só avisa. O app tenta de novo sozinho.
  Widget _unreachable(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.cloud_off, size: 48, color: palette.mutedInk),
        const SizedBox(height: 14),
        Text(
          context.s.online.serverDown,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  /// Abre o WhatsApp com o convite pronto. Se não abrir nada, o convite
  /// vai para a área de transferência.
  Future<void> _invite(String code) async {
    final o = context.s.online;
    final messenger = ScaffoldMessenger.of(context);
    final base = client.room?.inviteUrl;
    final text = base == null
        ? o.inviteText(code)
        : o.inviteLink(code, '${Invites.link(client.url, code, base: base)}');
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.https('wa.me', '/', {'text': text}),
        mode: LaunchMode.externalApplication,
      );
    } on Object {
      // Sem WhatsApp nem navegador.
    }
    if (opened) return;
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(o.inviteCopied)));
  }

  Widget _card(BuildContext context, List<Widget> children) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: palette.shadow, blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _heading(String text) => Text(
    text,
    style: const TextStyle(
      fontFamily: AppFonts.title,
      fontSize: 18,
      fontWeight: FontWeight.w600,
    ),
  );

  Widget _error(BuildContext context) {
    final code = client.error;
    if (code == null) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        context.s.online.errorText(code),
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }

  /// Lado a lado com a tela deitada; uma embaixo da outra com ela em pé.
  Widget _columns(BuildContext context, Widget first, Widget second) =>
      isLandscape(context)
      ? SideBySide([first, second], gap: 20, align: CrossAxisAlignment.center)
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const SizedBox(height: 16), second],
        );

  Widget _menu(BuildContext context) {
    final s = context.s;
    final o = s.online;
    final palette = context.palette;
    final me = _me;
    final quick = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ProfileAvatar(color: me.avatar, size: 44),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    o.playingAs,
                    style: TextStyle(fontSize: 12, color: palette.mutedInk),
                  ),
                  Text(
                    me.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _error(context),
        _card(context, [
          _heading(o.quickMatch),
          const SizedBox(height: 6),
          Text(o.quickMatchInfo, style: TextStyle(color: palette.mutedInk)),
          const SizedBox(height: 14),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _quick,
              icon: const Icon(Icons.bolt),
              label: Text(o.quickMatch),
            ),
          ),
        ]),
      ],
    );
    final private = _card(context, [
      _heading(o.privateRoom),
      const SizedBox(height: 6),
      Text(o.privateRoomInfo, style: TextStyle(color: palette.mutedInk)),
      const SizedBox(height: 14),
      SizedBox(
        height: 48,
        child: FilledButton.tonal(
          onPressed: _create,
          child: Text(o.createRoom),
        ),
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              maxLength: 4,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
              ],
              decoration: InputDecoration(
                labelText: o.roomCode,
                counterText: '',
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _join(),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 52,
            child: OutlinedButton(onPressed: _join, child: Text(o.join)),
          ),
        ],
      ),
    ]);
    return _columns(context, quick, private);
  }

  /// Saiu de uma partida com amigos: voltar a ela ou desistir.
  Widget _paused(BuildContext context, int players) {
    final o = context.s.online;
    final red = Theme.of(context).colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(context, [
          _heading(o.pausedTitle),
          const SizedBox(height: 6),
          Text(o.pausedBody, style: TextStyle(color: context.palette.mutedInk)),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed: client.returnToMatch,
            icon: const Icon(Icons.play_arrow),
            label: Text(o.returnToMatch, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              foregroundColor: red,
              side: BorderSide(color: red),
            ),
            onPressed: () => _giveUp(players),
            icon: const Icon(Icons.flag_outlined),
            label: Text(o.giveUpAndNew, textAlign: TextAlign.center),
          ),
        ]),
      ],
    );
  }

  Widget _queue(BuildContext context) {
    final o = context.s.online;
    final waiting = client.queueWaiting ?? 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: CircularProgressIndicator()),
        const SizedBox(height: 20),
        Text(
          o.searching,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(o.inQueue(waiting, 4), textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(
          o.botsFillSoon,
          textAlign: TextAlign.center,
          style: TextStyle(color: context.palette.mutedInk),
        ),
        const SizedBox(height: 28),
        OutlinedButton(onPressed: client.leave, child: Text(o.cancel)),
      ],
    );
  }

  /// A chave que põe a máquina nos lugares vazios; acesa quando ligada.
  Widget _fillBotsCard(BuildContext context, bool on) {
    final o = context.s.online;
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: on ? scheme.primaryContainer : palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: on ? scheme.primary : palette.gridLine,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        value: on,
        onChanged: client.setFillBots,
        secondary: Icon(
          Icons.smart_toy_outlined,
          size: 30,
          color: on ? scheme.primary : palette.mutedInk,
        ),
        title: Text(
          o.fillWithBots,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          o.fillWithBotsInfo,
          style: TextStyle(
            color: on ? scheme.onPrimaryContainer : palette.mutedInk,
            fontSize: 13,
          ),
        ),
        contentPadding: const EdgeInsets.fromLTRB(16, 2, 12, 2),
      ),
    );
  }

  Widget _lobby(BuildContext context, OnlineRoom room) {
    final o = context.s.online;
    final palette = context.palette;
    final isHost = room.host != null && room.host == client.me;
    final scheme = Theme.of(context).colorScheme;
    final bots = room.fillBots ?? false;
    final ready = room.readySeats.length;
    final empty = room.capacity - ready;
    final wide = isLandscape(context);
    final code = _card(context, [
      Text(
        o.shareCode,
        textAlign: TextAlign.center,
        style: TextStyle(color: palette.mutedInk),
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(width: 48), // o código fica no meio
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SelectableText(
                room.code,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppFonts.title,
                  fontSize: 42,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 8,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: o.copyCode,
            color: scheme.primary,
            onPressed: () => Clipboard.setData(ClipboardData(text: room.code)),
            icon: const Icon(Icons.copy, size: 22),
          ),
        ],
      ),
      const SizedBox(height: 4),
      SizedBox(
        height: 46,
        child: FilledButton.tonalIcon(
          onPressed: () => unawaited(_invite(room.code)),
          icon: const Icon(Icons.chat_outlined, size: 20),
          label: Text(o.inviteWhatsApp),
        ),
      ),
    ]);
    final tiles = [
      for (final seat in room.seats) _seatTile(context, room, seat),
      for (var i = room.seats.length; i < room.capacity; i++)
        _emptySeatTile(context, bots),
    ];
    final seats = _card(context, [
      Text(
        o.waitingPlayers(ready, room.capacity),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      if (wide)
        for (var i = 0; i < tiles.length; i += 2)
          Row(
            children: [
              Expanded(child: tiles[i]),
              const SizedBox(width: 12),
              Expanded(
                child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox(),
              ),
            ],
          )
      else
        ...tiles,
    ]);
    final hint = Text(
      bots && ready < 2 ? o.needOneFriend : o.onlyHostStarts,
      textAlign: TextAlign.center,
      style: TextStyle(color: palette.mutedInk, fontSize: 13),
    );
    final fill = isHost && room.fillBots != null && empty > 0
        ? _fillBotsCard(context, bots)
        : null;
    final start = isHost
        ? SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: ready >= 2 ? client.startNow : null,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  bots && empty > 0 ? o.startWithBots(empty) : o.startNow,
                ),
              ),
            ),
          )
        : null;
    final leave = SizedBox(
      height: wide ? 52 : 44,
      child: OutlinedButton(
        onPressed: client.leave,
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(o.leaveRoom)),
      ),
    );
    const gap = SizedBox(height: 12);
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _error(context),
          code,
          gap,
          seats,
          gap,
          hint,
          const SizedBox(height: 10),
          if (fill != null) ...[fill, gap],
          if (start != null) ...[start, const SizedBox(height: 8)],
          leave,
        ],
      );
    }
    // Deitada: convite e lugares em cima, o que decide o início embaixo.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _error(context),
        IntrinsicHeight(
          child: SideBySide(
            [code, seats],
            gap: 16,
            flex: const [5, 6],
            align: CrossAxisAlignment.stretch,
          ),
        ),
        gap,
        hint,
        const SizedBox(height: 10),
        SideBySide(
          [
            ?fill,
            if (start == null)
              leave
            else
              SideBySide([leave, start], gap: 12, flex: const [2, 3]),
          ],
          gap: 16,
          flex: const [5, 6],
          align: CrossAxisAlignment.center,
        ),
      ],
    );
  }

  /// Quem já entrou na sala. Com a tela deitada, os lugares ficam dois a
  /// dois, e o "Você" desce para a linha de baixo.
  Widget _seatTile(BuildContext context, OnlineRoom room, OnlineSeat seat) {
    final s = context.s;
    final o = s.online;
    final palette = context.palette;
    final wide = isLandscape(context);
    final mine = seat.color == client.me;
    final host = seat.color == room.host;
    // Deitada, a estrela desce para sobrar largura para o apelido.
    final star = Icon(
      Icons.star,
      size: wide ? 14 : 18,
      color: palette.mutedInk,
    );
    final note = !seat.ready
        ? o.seatDeciding
        : wide && mine
        ? s.you
        : null;
    return _seatRow(
      border: context.playerColor(seat.color),
      picture: ProfileAvatar(color: seat.avatar, size: 32),
      label: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            mine && !wide ? '${seat.name} (${s.you})' : seat.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (note != null || (wide && host))
            Row(
              children: [
                if (note != null)
                  Flexible(
                    child: Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: palette.mutedInk),
                    ),
                  ),
                if (wide && host) ...[
                  if (note != null) const SizedBox(width: 4),
                  star,
                ],
              ],
            ),
        ],
      ),
      icons: [
        if (!seat.connected)
          Icon(
            Icons.cloud_off,
            size: 18,
            color: palette.mutedInk,
            semanticLabel: o.seatAway,
          ),
        if (host && !wide) star,
      ],
    );
  }

  /// Lugar vazio, ou da máquina se ela for completar a sala.
  Widget _emptySeatTile(BuildContext context, bool bot) {
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;
    return _seatRow(
      border: bot ? scheme.primary : palette.gridLine,
      fill: bot ? scheme.primaryContainer : null,
      picture: bot
          ? Icon(Icons.smart_toy_outlined, size: 22, color: scheme.primary)
          : null,
      label: bot
          ? const Text('Bot', style: TextStyle(fontWeight: FontWeight.w600))
          : Text('…', style: TextStyle(color: palette.mutedInk)),
    );
  }

  Widget _seatRow({
    required Color border,
    required Widget label,
    Color? fill,
    Widget? picture,
    List<Widget> icons = const [],
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            border: Border.all(color: border, width: 2),
          ),
          child: picture,
        ),
        const SizedBox(width: 10),
        Expanded(child: label),
        for (final icon in icons) ...[const SizedBox(width: 4), icon],
      ],
    ),
  );
}

/// "Como quer ser chamado?", com o apelido já preenchido.
class _AskNameDialog extends StatefulWidget {
  const _AskNameDialog({required this.initial});

  final String initial;

  @override
  State<_AskNameDialog> createState() => _AskNameDialogState();
}

class _AskNameDialogState extends State<_AskNameDialog> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() => Navigator.of(context).pop(_name.text);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final o = s.online;
    return AlertDialog(
      // Com o teclado aberto e a tela deitada sobra pouca altura.
      scrollable: true,
      title: Text(o.askName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            o.askNameInfo,
            style: TextStyle(color: context.palette.mutedInk),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('askNameField'),
            controller: _name,
            autofocus: true,
            maxLength: PlayerProfile.maxNickname,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _done(),
            decoration: InputDecoration(
              labelText: s.nickname,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [FilledButton(onPressed: _done, child: Text(o.done))],
    );
  }
}
