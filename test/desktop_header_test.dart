import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/app_invite/app_invite.dart';
import 'package:ludo/l10n/strings.dart';
import 'package:ludo/l10n/strings_en.dart';
import 'package:ludo/l10n/strings_pt.dart';
import 'package:ludo/main.dart';
import 'package:ludo/ui/brand/logo.dart';
import 'package:ludo/ui/desktop_header.dart';
import 'package:ludo/ui/home_screen.dart';
import 'package:ludo/ui/settings_sheet.dart';
import 'package:material_ui/material_ui.dart';

import 'app_invite_test.dart' show FakeInvite;

void main() {
  const pt = StringsPt();

  Future<void> open(
    WidgetTester tester, {
    AppInviteKind? kind = AppInviteKind.closedTest,
    Size size = const Size(1280, 720),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      LudoApp(
        appInvite: FakeInvite(null)
          ..header = kind == null
              ? null
              : (
                  kind: kind,
                  link: Uri.parse('https://vludo.com.br/play/?convite=1'),
                ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('fora do computador não há cabeçalho', (tester) async {
    await open(tester, kind: null);
    expect(find.byType(DesktopHeaderFrame), findsNothing);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
  });

  testWidgets('a tela fica abaixo, com a ajuda e as configurações em cima', (
    tester,
  ) async {
    await open(tester);
    expect(find.text(pt.headerTest), findsOneWidget);
    expect(find.byType(GameWordmark), findsNWidgets(2));
    final home = tester.getRect(find.byType(HomeScreen));
    for (final icon in [Icons.settings_outlined, Icons.help_outline]) {
      expect(find.byIcon(icon), findsOneWidget);
      expect(tester.getRect(find.byIcon(icon)).bottom, lessThan(home.top));
    }
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsSheet), findsOneWidget);
    // Com outra tela por cima, só ficam o convite e o idioma.
    expect(find.text(pt.headerTest), findsOneWidget);
    expect(find.byTooltip(pt.howToPlay), findsNothing);
  });

  testWidgets('o botão abre o QR code, e o idioma troca na hora', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text(pt.headerTest));
    await tester.pumpAndSettle();
    expect(find.text(pt.headerTestTitle), findsOneWidget);
    expect(
      tester.widget<QrCodeView>(find.byType(QrCodeView)).data,
      'https://vludo.com.br/play/?convite=1',
    );
    await tester.tapAt(const Offset(20, 700));
    await tester.pumpAndSettle();
    expect(find.byType(QrCodeView), findsNothing);

    await tester.tap(find.byTooltip(pt.languageTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppLanguage.en.nativeName!));
    await tester.pumpAndSettle();
    expect(find.text(const StringsEn().headerTest), findsOneWidget);
  });

  testWidgets('depois do lançamento, chama para a loja', (tester) async {
    await open(tester, kind: AppInviteKind.store);
    await tester.tap(find.text(pt.storeInviteYes));
    await tester.pumpAndSettle();
    expect(find.text(pt.headerStoreTitle), findsOneWidget);
  });

  testWidgets('a janela encolhe: o cabeçalho some e os cantos voltam', (
    tester,
  ) async {
    await open(tester);
    tester.view.physicalSize = const Size(420, 800);
    await tester.pumpAndSettle();
    expect(find.text(pt.headerTest), findsNothing);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
    expect(find.byIcon(Icons.help_outline), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
