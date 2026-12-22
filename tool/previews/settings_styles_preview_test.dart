// Prévia do seletor de estilos nas configurações (build/previews).
// Rodar com: flutter test tool/previews/settings_styles_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/audio/sound_effects.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_scope.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/colors.dart';
import 'package:ludo/ui/settings_sheet.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('seletor de estilos', (tester) async {
    tester.view.physicalSize = const Size(360, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    final settings = AppSettings(store)..boardStyle = BoardStyleId.dogs;
    final key = GlobalKey();
    await tester.pumpWidget(
      AppScope(
        settings: settings,
        saves: GameSaves(store),
        sounds: SoundEffects(settings),
        child: MaterialApp(
          theme: ThemeData(extensions: const [LudoPalette.light]),
          home: Scaffold(
            body: RepaintBoundary(
              key: key,
              child: SingleChildScrollView(
                child: SettingsSheet(settings: settings),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/configuracoes-estilos.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
