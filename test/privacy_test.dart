import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/l10n/strings.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:material_ui/material_ui.dart';

import 'game_screen_test.dart' show usePhone;

void main() {
  test('a política tem as mesmas seções em todos os idiomas', () {
    for (final lang in AppLanguage.values.where(
      (l) => l != AppLanguage.system,
    )) {
      final s = lang.strings;
      final withEmail = s.privacySections(
        app: 'V-Ludo',
        author: 'Autor',
        email: 'a@b.c',
      );
      final without = s.privacySections(
        app: 'V-Ludo',
        author: 'Autor',
        email: '',
      );
      expect(withEmail, hasLength(11), reason: lang.name);
      expect(withEmail.first.$2, contains('V-Ludo'), reason: lang.name);
      expect(withEmail.last.$2, contains('a@b.c'), reason: lang.name);
      expect(without.last.$2, isNot(contains('@')), reason: lang.name);
      expect(without.last.$2, contains('Autor'), reason: lang.name);
    }
  });

  testWidgets('Configurações > Sobre > Política de privacidade', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(LudoApp(store: MemoryStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sobre o V-Ludo'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Sobre o V-Ludo'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Política de privacidade'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Política de privacidade'));
    await tester.pumpAndSettle();
    expect(find.text('Resumo'), findsOneWidget);
    expect(find.textContaining('não vende dados pessoais'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Política de privacidade'), findsOneWidget);
  });
}
