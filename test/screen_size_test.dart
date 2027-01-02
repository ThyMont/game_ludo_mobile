import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/ui/tablet_zoom.dart';
import 'package:material_ui/material_ui.dart';

import 'landscape_screens.dart';

/// Maior rolagem entre as áreas à vista, sem contar campos de texto.
double _roll(WidgetTester tester) {
  var roll = 0.0;
  for (final s in tester.stateList<ScrollableState>(
    find.byType(Scrollable).hitTestable(),
  )) {
    if (s.context.findAncestorWidgetOfExactType<EditableText>() != null) {
      continue;
    }
    if (s.position.maxScrollExtent > roll) roll = s.position.maxScrollExtent;
  }
  return roll;
}

/// Menor escala dos botões à vista.
double _scale(WidgetTester tester) {
  var scale = double.infinity;
  for (final e
      in find
          .byWidgetPredicate((w) => w is ButtonStyleButton || w is IconButton)
          .hitTestable()
          .evaluate()) {
    final b = e.renderObject! as RenderBox;
    final h =
        (b.localToGlobal(Offset(0, b.size.height)) -
                b.localToGlobal(Offset.zero))
            .distance;
    if (h / b.size.height < scale) scale = h / b.size.height;
  }
  return scale;
}

void main() {
  setUpAll(() async {
    for (final (name, path) in const [
      ('Nunito', 'assets/fonts/Nunito.ttf'),
      ('Fredoka', 'assets/fonts/Fredoka.ttf'),
    ]) {
      final bytes = ByteData.sublistView(File(path).readAsBytesSync());
      await (FontLoader(name)..addFont(Future.value(bytes))).load();
    }
  });

  const pt = {'ludo.language': 'pt'};

  test('no celular não há ampliação', () {
    expect(TabletZoom.zoomFor(const Size(384, 724)), 1);
    expect(TabletZoom.zoomFor(const Size(1000, 440)), 1);
    expect(TabletZoom.zoomFor(const Size(960, 1480)), closeTo(1.6, 0.01));
    expect(TabletZoom.zoomFor(const Size(3000, 2000)), TabletZoom.maxZoom);
  });

  for (final size in const [Size(960, 1480), Size(1536, 904)]) {
    final name = '${size.width.round()}x${size.height.round()}';
    testWidgets('no tablet $name todos os menus crescem', (tester) async {
      await visitMenus(
        tester,
        size,
        settings: pt,
        onScreen: (screen) async {
          expect(tester.takeException(), isNull, reason: screen);
          expect(_scale(tester), greaterThan(1.45), reason: screen);
        },
      );
    });
    testWidgets('no tablet $name o fim de partida cresce', (tester) async {
      await visitEnd(
        tester,
        size,
        textScale: 1.3,
        onScreen: (screen) async => expect(_scale(tester), greaterThan(1.45)),
      );
    });
  }

  testWidgets('no celular pequeno, Salvar do perfil cabe', (tester) async {
    await visitMenus(
      tester,
      const Size(360, 640),
      settings: pt,
      onScreen: (screen) async {
        if (screen == 'editar-perfil') expect(_roll(tester), 0);
      },
    );
  });

  testWidgets('no celular pequeno, o fim de partida cabe', (tester) async {
    await visitEnd(
      tester,
      const Size(360, 640),
      onScreen: (screen) async => expect(_roll(tester), 0),
    );
  });

  testWidgets(
    'deitado, perfil, configurações e personalizar não encolhem demais',
    (tester) async {
      await visitMenus(
        tester,
        const Size(775, 366),
        settings: pt,
        onScreen: (screen) async {
          if (const {
            'perfil',
            'configuracoes',
            'personalizar',
          }.contains(screen)) {
            expect(_scale(tester), greaterThan(0.85), reason: screen);
          }
        },
      );
    },
  );
}
