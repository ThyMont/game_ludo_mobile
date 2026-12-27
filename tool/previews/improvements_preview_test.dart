// Prévia de Personalizar, Configurações, sala com convite e revanche
// (imagens em build/previews). Rodar com:
// flutter test tool/previews/improvements_preview_test.dart
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/main.dart';
import 'package:ludo/online/online_client.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/customize_screen.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:ludo/ui/online_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:vludo_server/vludo_server.dart';

import '../../test/online/online_rematch_test.dart' show finish;

final _key = GlobalKey();

Future<void> _shot(WidgetTester tester, String name) =>
    tester.runAsync(() async {
      final boundary =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/melhorias-$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });

Future<void> _open(
  WidgetTester tester,
  Size size,
  Map<String, String> values,
) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _key,
      child: LudoApp(
        store: MemoryStore({'ludo.tutorialSeen': 'true', ...values}),
        version: '0.1.0 (4)',
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    Future<void> f(String n, String p) async =>
        (FontLoader(n)..addFont(
              Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
            ))
            .load();
    await f('Nunito', 'assets/fonts/Nunito.ttf');
    await f('Fredoka', 'assets/fonts/Fredoka.ttf');
    await f(
      'MaterialIcons',
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/'
          'MaterialIcons-Regular.otf',
    );
  });

  for (final (name, size) in const [
    ('em-pe', Size(390, 844)),
    ('deitado', Size(827, 386)),
  ]) {
    for (final (mode, language) in const [
      ('light', 'pt'),
      ('dark', 'pt'),
      ('light', 'fr'),
    ]) {
      testWidgets('telas $name $mode $language', (tester) async {
        await _open(tester, size, {
          'ludo.themeMode': mode,
          'ludo.language': language,
        });
        await tester.tap(find.byIcon(Icons.settings_outlined).first);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await _shot(tester, 'config-$name-$mode-$language');
        await tester.ensureVisible(find.byIcon(Icons.palette_outlined).last);
        await tester.tap(find.byIcon(Icons.palette_outlined).last);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(CustomizeScreen), findsOneWidget);
        await _shot(tester, 'personalizar-$name-$mode-$language');
      });
    }

    testWidgets('sala e revanche $name', (tester) async {
      final lobby = Lobby(
        random: Random(3),
        timings: const RoomTimings(botDelay: Duration(seconds: 30)),
      );
      final server = (await tester.runAsync(
        () => io.serve(buildHandler(lobby), InternetAddress.loopbackIPv4, 0),
      ))!;
      addTearDown(() => server.close(force: true));
      final url = 'ws://127.0.0.1:${server.port}/ws';
      Future<void> wait(bool Function() done) async {
        for (var i = 0; i < 200 && !done(); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(done(), isTrue);
      }

      bool shows(Finder f) => f.evaluate().isNotEmpty;
      await _open(tester, size, {
        'ludo.themeMode': 'light',
        'ludo.language': 'pt',
        'ludo.online.server': url,
        'ludo.online.named': '1',
      });
      await tester.tap(find.text('Online'));
      await wait(() => shows(find.text('Criar sala')));
      await tester.ensureVisible(find.text('3').first);
      await tester.tap(find.text('3').first);
      await tester.ensureVisible(find.text('Criar sala'));
      await tester.tap(find.text('Criar sala'));
      await wait(() => shows(find.text('Convidar no WhatsApp')));
      final room = lobby.rooms.values.single;
      final friends = <OnlineClient>[];
      for (final (friend, avatar) in const [
        ('Bia', PlayerColor.green),
        ('Caio', PlayerColor.blue),
      ]) {
        final client = OnlineClient(url: url, store: MemoryStore());
        await tester.runAsync(client.connect);
        client.joinRoom(code: room.code, name: friend, avatar: avatar);
        await wait(() => client.room != null);
        if (friends.isEmpty) {
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await _shot(tester, 'sala-$name');
        }
        friends.add(client);
      }
      await wait(() => shows(find.byType(GameScreen)));
      finish(room, room.seats[1].color);
      await wait(() => shows(find.text('Revanche')));
      await wait(() => friends.first.room!.phase == 'finished');
      friends.first.rematch(name: 'Bia', avatar: PlayerColor.green);
      await wait(() => shows(find.text('Bia já quer a revanche')));
      await tester.pump(const Duration(seconds: 3));
      await _shot(tester, 'placar-$name');
      await tester.tap(find.text('Revanche'));
      await wait(() => !shows(find.byType(GameScreen)));
      expect(find.byType(OnlineScreen), findsOneWidget);
      await wait(() => shows(find.text(room.code)));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await _shot(tester, 'espera-$name');

      await tester.pumpWidget(const SizedBox());
      for (final f in friends) {
        f.dispose();
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      lobby.dispose();
      await tester.pump(const Duration(seconds: 10));
    });
  }
}
