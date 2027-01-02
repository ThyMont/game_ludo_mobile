// Prévia das Configurações e de Personalizar (imagens em build/previews).
// Rodar com: flutter test tool/previews/settings_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/app_info.dart';
import 'package:ludo/main.dart';
import 'package:ludo/online/online_client.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:material_ui/material_ui.dart';

final _key = GlobalKey();

Future<void> _save(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull, reason: name);
  await tester.runAsync(() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/previews/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _shots(
  WidgetTester tester,
  String name,
  Size size, {
  Map<String, String> settings = const {},
  ReleasePhase phase = ReleasePhase.beta,
}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _key,
      child: LudoApp(
        store: MemoryStore({'ludo.tutorialSeen': 'true', ...settings}),
        phase: phase,
        version: '0.1.0 (4)',
        serverProbe: (_) async => ServerCheck.up,
      ),
    ),
  );
  const second = Duration(seconds: 1);
  await tester.pump(second);
  await tester.tap(find.byIcon(Icons.settings_rounded));
  await tester.pump();
  await tester.pump(second);
  await _save(tester, 'config-$name');
  await tester.tap(find.byIcon(Icons.palette_rounded).last);
  await tester.pump();
  await tester.pump(second);
  await _save(tester, 'personalizar-$name');
  await tester.pumpWidget(const SizedBox());
}

// A área útil do celular de quem pediu a tela, e o tablet.
const _sizes = {
  'p': Size(384, 724),
  'l': Size(775, 366),
  'tablet-l': Size(1152, 720),
  'tablet-p': Size(720, 1152),
  'pequeno-p': Size(360, 640),
  'pequeno-l': Size(640, 360),
};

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

  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    testWidgets(name, (tester) => _shots(tester, name, size));
    testWidgets(
      '$name, letra grande em francês, no lançamento',
      (tester) => _shots(
        tester,
        '$name-fr',
        size,
        phase: ReleasePhase.launch,
        settings: {'ludo.textSize': 'large', 'ludo.language': 'fr'},
      ),
    );
  }

  for (final style in BoardStyleId.values) {
    for (final theme in ['light', 'dark']) {
      testWidgets('${style.name} $theme', (tester) async {
        final settings = {
          'ludo.boardStyle': style.name,
          'ludo.themeMode': theme,
        };
        await _shots(
          tester,
          '${style.name}-$theme',
          _sizes['p']!,
          settings: settings,
        );
      });
    }
  }
}
