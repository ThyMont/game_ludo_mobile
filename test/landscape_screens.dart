import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/main.dart';
import 'package:ludo/progress/progress.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/tablet_zoom.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:vludo_server/vludo_server.dart';

import 'end_screen_test.dart' show EndPreviewScreen;

typedef OnScreen = Future<void> Function(String name);

final _nickname = find.textContaining(RegExp(r'^\S+ \S+ \d\d$'));

void _view(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.reset);
}

Future<void> _settle(WidgetTester tester) async {
  for (var t = 0; t < 900; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Passa pelas telas de menu, uma a uma, e chama [onScreen] em cada uma.
Future<void> visitMenus(
  WidgetTester tester,
  Size size, {
  required OnScreen onScreen,
  Map<String, String> settings = const {},
  Widget Function(Widget app) wrap = _same,
}) async {
  _view(tester, size);
  final store = MemoryStore({'ludo.tutorialSeen': 'true', ...settings});
  await GameSaves(store).save(
    SavedGame(
      setup: LocalGameSetup.standard,
      state: GameState.initial(PlayerColor.values),
    ),
  );
  await tester.pumpWidget(wrap(LudoApp(store: store)));
  await _settle(tester);
  Future<void> tap(Finder f) async {
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await _settle(tester);
  }

  Future<void> close() async {
    final x = find.byTooltip('Fechar');
    if (x.evaluate().isNotEmpty) return tap(x);
    // Em pé não há X: fecha como o botão voltar.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await _settle(tester);
  }

  Future<void> back() => tap(find.byTooltip('Voltar'));

  await onScreen('inicio');
  await tap(find.text('Jogo local'));
  await onScreen('nova-partida');
  await close();

  await tap(find.byTooltip('Configurações'));
  await onScreen('configuracoes');
  await tap(find.text('Sobre'));
  await onScreen('sobre');
  // O voltar cai nas configurações, que ficaram abertas.
  await back();
  await close();

  await tap(find.byTooltip('Como jogar'));
  await onScreen('como-jogar');
  await back();

  await tap(find.text('Personalizar'));
  await onScreen('personalizar');
  await back();

  await tap(_nickname);
  await onScreen('perfil');
  await tap(find.byTooltip('Editar perfil'));
  await onScreen('editar-perfil');
  await close();
  await back();

  // Primeira vez no app: convite para aprender.
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(wrap(LudoApp(store: MemoryStore({...settings}))));
  await _settle(tester);
  await tap(find.text('Jogo local'));
  await onScreen('convite');
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

/// Fim de partida, com o quadro de XP.
Future<void> visitEnd(
  WidgetTester tester,
  Size size, {
  required OnScreen onScreen,
  double textScale = 1,
  Widget Function(Widget app) wrap = _same,
}) async {
  _view(tester, size);
  const score = MatchScore(
    placement: 100,
    captures: 15,
    piecesHome: 20,
    streak: 0,
  );
  await tester.pumpWidget(
    wrap(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Nunito'),
        builder: (context, child) => TabletZoom(
          builder: (context, media) => MediaQuery(
            data: media.copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
        home: EndPreviewScreen(
          won: true,
          outcome: MatchOutcome(
            score: score,
            before: LevelProgress.of(420),
            after: LevelProgress.of(420 + score.total),
            streak: 1,
          ),
        ),
      ),
    ),
  );
  for (var t = 0; t < 4000; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await onScreen('fim');
  await tester.pumpWidget(const SizedBox());
}

/// Menu do online, sala com amigos e fila, com o servidor de verdade.
Future<void> visitOnline(
  WidgetTester tester,
  Size size, {
  required OnScreen onScreen,
  Map<String, String> settings = const {},
  Widget Function(Widget app) wrap = _same,
}) async {
  _view(tester, size);
  final server = (await tester.runAsync(
    () => io.serve(
      buildHandler(
        Lobby(random: Random(5), queueFill: const Duration(minutes: 5)),
      ),
      InternetAddress.loopbackIPv4,
      0,
    ),
  ))!;
  Future<void> until(Finder f) async {
    for (var i = 0; i < 600 && f.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await _settle(tester);
  }

  Future<void> open(String address) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      wrap(
        LudoApp(
          store: MemoryStore({
            'ludo.tutorialSeen': 'true',
            'ludo.online.named': '1',
            'ludo.online.server': address,
            ...settings,
          }),
        ),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('Online'));
    await _settle(tester);
  }

  await open('ws://127.0.0.1:${server.port}/ws');
  await until(find.text('Sala com amigos'));
  await onScreen('online');
  await tester.tap(find.widgetWithText(FilledButton, 'Partida rápida'));
  await until(find.text('Cancelar'));
  await onScreen('online-fila');
  await tester.tap(find.text('Cancelar'));
  await until(find.text('Criar sala'));
  await tester.ensureVisible(find.text('Criar sala'));
  await tester.pump();
  await tester.tap(find.text('Criar sala'));
  await until(find.text('Sair da sala'));
  await onScreen('online-sala');

  await open('ws://127.0.0.1:9/ws');
  await until(find.text('Servidor indisponível no momento'));
  await onScreen('online-indisponivel');
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(() => server.close(force: true));
  await tester.pump(const Duration(seconds: 5));
}

Widget _same(Widget app) => app;
