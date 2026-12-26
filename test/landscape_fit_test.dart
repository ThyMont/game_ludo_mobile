import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'landscape_screens.dart';

/// Com o app deitado, nenhuma tela de menu pode precisar de rolagem.
void main() {
  for (final (size, text) in const [
    (Size(915, 412), 'medium'),
    (Size(800, 360), 'medium'),
    (Size(640, 360), 'medium'),
    (Size(720, 360), 'large'),
    (Size(1280, 800), 'large'),
  ]) {
    final name = '${size.width.round()}x${size.height.round()} $text';
    Future<void> fits(WidgetTester tester, String screen) async {
      expect(tester.takeException(), isNull, reason: screen);
      final view = Offset.zero & size;
      for (final state in tester.stateList<ScrollableState>(
        find.byType(Scrollable),
      )) {
        // Campos de texto têm uma rolagem própria.
        if (state.context.findAncestorWidgetOfExactType<EditableText>() !=
            null) {
          continue;
        }
        expect(
          state.position.maxScrollExtent,
          moreOrLessEquals(0, epsilon: 0.5),
          reason: '$screen rola',
        );
      }
      // E nada sai da tela.
      for (final box in find.byType(FittedBox).hitTestable().evaluate()) {
        final render = box.renderObject! as RenderBox;
        final rect = render.localToGlobal(Offset.zero) & render.size;
        expect(
          view.inflate(0.5).contains(rect.topLeft) &&
              view.inflate(0.5).contains(rect.bottomRight),
          isTrue,
          reason: '$screen passa da tela: $rect',
        );
      }
    }

    final settings = {'ludo.textSize': text};
    testWidgets('menus sem rolar: $name', (tester) async {
      await visitMenus(
        tester,
        size,
        settings: settings,
        onScreen: (screen) => fits(tester, screen),
      );
    });
    testWidgets('fim de partida sem rolar: $name', (tester) async {
      await visitEnd(
        tester,
        size,
        textScale: text == 'large' ? 1.3 : 1,
        onScreen: (screen) => fits(tester, screen),
      );
    });
    testWidgets('online sem rolar: $name', (tester) async {
      await visitOnline(
        tester,
        size,
        settings: settings,
        onScreen: (screen) => fits(tester, screen),
      );
    });
  }

  // Com o teclado aberto sobra pouca altura: o campo tem de continuar à
  // vista, e do mesmo tamanho.
  testWidgets('o teclado não cobre o campo do apelido', (tester) async {
    const size = Size(800, 360);
    const keyboard = 200.0;
    var seen = false;
    await visitMenus(
      tester,
      size,
      onScreen: (screen) async {
        if (screen != 'editar-perfil') return;
        final field = find.byType(EditableText);
        final before = tester.getRect(field);
        await tester.showKeyboard(field);
        tester.view.viewInsets = const FakeViewPadding(bottom: keyboard * 2);
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        final typing = tester.getRect(field);
        expect(tester.takeException(), isNull);
        expect(typing.top, greaterThanOrEqualTo(0));
        expect(typing.bottom, lessThanOrEqualTo(size.height - keyboard));
        expect(typing.height, moreOrLessEquals(before.height, epsilon: 0.5));
        tester.view.resetViewInsets();
        await tester.pump(const Duration(seconds: 1));
        seen = true;
      },
    );
    expect(seen, isTrue);
  });
}
