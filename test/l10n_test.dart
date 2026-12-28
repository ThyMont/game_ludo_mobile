import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/l10n/strings.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:material_ui/material_ui.dart';

import 'game_screen_test.dart' show usePhone;

void main() {
  group('idioma automático', () {
    test('segue o celular entre os idiomas que temos', () {
      expect(
        AppLanguage.fromLocales(const [Locale('es', 'MX')]),
        AppLanguage.es,
      );
      expect(
        AppLanguage.fromLocales(const [Locale('pt', 'PT')]),
        AppLanguage.pt,
      );
      expect(
        AppLanguage.fromLocales(const [Locale('zh', 'CN')]),
        AppLanguage.en,
      );
      expect(AppLanguage.fromLocales(const [Locale('fr')]), AppLanguage.fr);
    });

    test('usa o próximo idioma da lista do celular e, sem nenhum, inglês', () {
      expect(
        AppLanguage.fromLocales(const [Locale('de'), Locale('es')]),
        AppLanguage.es,
      );
      expect(AppLanguage.fromLocales(const [Locale('de')]), AppLanguage.en);
      expect(AppLanguage.fromLocales(const []), AppLanguage.en);
    });
  });

  test('todos os idiomas têm todos os textos', () {
    for (final language in AppLanguage.values.skip(1)) {
      final s = language.strings;
      expect(s.language, language);
      expect(s.rules, hasLength(8), reason: language.name);
      for (var i = 0; i < 5; i++) {
        expect(s.levelName(i), isNotEmpty);
      }
      for (final c in PlayerColor.values) {
        expect(s.colorName(c), isNotEmpty);
      }
      for (final id in BoardStyleId.values) {
        expect(s.styleLabel(id), isNotEmpty);
        expect(s.styleAbout(id), isNotEmpty);
      }
      expect(s.place(1), isNotEmpty);
      expect(s.joinNames(['A', 'B', 'C']), contains('A'));
    }
  });

  testWidgets('trocar o idioma nas Configurações muda a tela na hora', (
    tester,
  ) async {
    usePhone(tester);
    final store = MemoryStore();
    await tester.pumpWidget(LudoApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('Jogo local'), findsOneWidget);

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Automático (Português)'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Automático (Português)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    // O nome no botão da tela inicial e no título da janela.
    expect(find.text('Settings'), findsNWidgets(2));
    expect(store.read('ludo.language'), 'en');

    Navigator.of(tester.element(find.text('Settings').last)).pop();
    await tester.pumpAndSettle();
    expect(find.text('Play offline'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
  });

  testWidgets('celular em alemão abre em inglês', (tester) async {
    usePhone(tester);
    tester.platformDispatcher.localesTestValue = const [Locale('de', 'DE')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(LudoApp(store: MemoryStore()));
    await tester.pumpAndSettle();
    expect(find.text('Play offline'), findsOneWidget);
  });

  testWidgets('escolha salva vale ao abrir de novo', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      LudoApp(store: MemoryStore({'ludo.language': 'es'})),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jugar sin conexión'), findsOneWidget);
  });
}
