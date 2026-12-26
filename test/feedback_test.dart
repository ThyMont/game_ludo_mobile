import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/app_info.dart';
import 'package:ludo/l10n/strings.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/feedback.dart';

import 'game_screen_test.dart' show usePhone;

void main() {
  test('o e-mail já sai endereçado, com a versão e o aparelho', () {
    for (final language in AppLanguage.values) {
      final uri = feedbackUri(
        language.strings,
        version: '0.1.0 (4)',
        device: 'samsung SM-A546E, Android 16',
      );
      expect(uri.scheme, 'mailto');
      expect(uri.path, AppInfo.contactEmail);
      // O e-mail mostraria "+" no lugar dos espaços.
      expect(uri.query, isNot(contains('+')));
      final body = uri.queryParameters['body']!;
      expect(body, contains('V-Ludo 0.1.0 (4)\nsamsung SM-A546E, Android 16'));
      expect(uri.queryParameters['subject'], contains('V-Ludo'));
    }
  });

  testWidgets('sem app de e-mail, mostra o endereço', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(LudoApp(store: MemoryStore()));
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Enviar opinião'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enviar opinião'));
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text(AppInfo.contactEmail), findsOneWidget);
    await tester.tap(find.text('Copiar e-mail'));
    await tester.pumpAndSettle();
    expect(find.text(AppInfo.contactEmail), findsNothing);
  });
}
