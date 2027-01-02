import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/app_invite/app_invite.dart';
import 'package:ludo/app_invite/platform_app_invite.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/l10n/strings.dart';
import 'package:ludo/l10n/strings_pt.dart';
import 'package:ludo/main.dart';
import 'package:ludo/ui/app_scope.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/end_screen.dart';
import 'package:ludo/ui/home_invite_card.dart';

import 'game_screen_test.dart' show calmAnimations, usePhone;
import 'second_place_screen_test.dart' show playLocal;

/// Faz o papel da página do navegador.
class FakeInvite implements AppInvite {
  FakeInvite(this.card);
  @override
  AppInviteKind? card;
  int accepted = 0;

  @override
  void accept() => accepted++;

  @override
  void dismiss() => card = homeCard = null;

  @override
  HeaderInvite? header;

  @override
  AppInviteKind? homeCard;

  @override
  void dismissHome() => homeCard = null;
}

void main() {
  // Com as letras de verdade, para conferir se os textos cabem.
  setUpAll(() async {
    for (final (name, file) in const [
      ('Nunito', 'assets/fonts/Nunito.ttf'),
      ('Fredoka', 'assets/fonts/Fredoka.ttf'),
    ]) {
      final bytes = ByteData.sublistView(File(file).readAsBytesSync());
      await (FontLoader(name)..addFont(Future.value(bytes))).load();
    }
  });

  /// Joga até o placar, com a página oferecendo [invite].
  Future<void> finish(
    WidgetTester tester,
    AppInvite? invite, {
    Map<String, String> settings = const {},
  }) async {
    await playLocal(
      tester,
      winner: PlayerColor.yellow,
      settings: settings,
      wrap: (app) => LudoApp(store: (app as LudoApp).store, appInvite: invite),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.tap(find.text(const StringsPt().seeResults));
    await tester.pumpAndSettle();
  }

  const pt = StringsPt();

  test('fora do navegador não há convite', () {
    expect(createAppInvite(), isNull);
  });

  testWidgets('sem convite, o placar não muda', (tester) async {
    usePhone(tester);
    await finish(tester, FakeInvite(null));
    expect(find.text(pt.notNow), findsNothing);
  });

  testWidgets('teste fechado: abre os passos e o cartão fica', (tester) async {
    usePhone(tester);
    final invite = FakeInvite(AppInviteKind.closedTest);
    await finish(tester, invite);
    expect(find.text(pt.testInvite), findsOneWidget);
    await tester.ensureVisible(find.text(pt.testInviteYes));
    await tester.tap(find.text(pt.testInviteYes));
    await tester.pump();
    expect(invite.accepted, 1);
    expect(find.text(pt.testInvite), findsOneWidget);
  });

  testWidgets('iPhone: ensina a salvar na tela de início', (tester) async {
    usePhone(tester);
    final invite = FakeInvite(AppInviteKind.homeScreen);
    await finish(tester, invite);
    expect(find.text(pt.homeScreenInvite), findsOneWidget);
    await tester.ensureVisible(find.text(pt.homeScreenInviteYes));
    await tester.tap(find.text(pt.homeScreenInviteYes));
    await tester.pump();
    expect(invite.accepted, 1);
  });

  testWidgets('tela inicial: o cartão aceita, e o X só dispensa ali', (
    tester,
  ) async {
    usePhone(tester);
    final invite = FakeInvite(AppInviteKind.homeScreen)
      ..homeCard = AppInviteKind.homeScreen;
    await tester.pumpWidget(LudoApp(appInvite: invite));
    await tester.pumpAndSettle();
    await tester.tap(find.text(pt.homeScreenInvite));
    expect(invite.accepted, 1);
    await tester.tap(find.byTooltip(pt.notNow));
    await tester.pump();
    expect(find.byType(HomeInviteCard), findsNothing);
    expect(invite.card, AppInviteKind.homeScreen);
  });

  testWidgets('loja: baixar fecha o cartão', (tester) async {
    usePhone(tester);
    final invite = FakeInvite(AppInviteKind.store);
    await finish(tester, invite);
    await tester.ensureVisible(find.text(pt.storeInviteYes));
    await tester.tap(find.text(pt.storeInviteYes));
    await tester.pump();
    expect(invite.accepted, 1);
    expect(find.text(pt.storeInvite), findsNothing);
  });

  testWidgets('"Agora não" some com o cartão', (tester) async {
    usePhone(tester);
    final invite = FakeInvite(AppInviteKind.closedTest);
    await finish(tester, invite);
    await tester.ensureVisible(find.text(pt.notNow));
    await tester.tap(find.text(pt.notNow));
    await tester.pump();
    expect(invite.card, isNull);
    expect(find.text(pt.testInvite), findsNothing);
  });

  for (final size in const [Size(320, 568), Size(640, 320)]) {
    testWidgets('cabe na tela inicial: $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.view.physicalSize = size;
      for (final kind in AppInviteKind.values) {
        await tester.pumpWidget(
          LudoApp(
            key: ValueKey(kind),
            appInvite: FakeInvite(null)..homeCard = kind,
          ),
        );
        for (final language in AppLanguage.values) {
          final settings = AppScope.peek(
            tester.element(find.byType(HomeInviteCard)),
          )!.settings;
          settings
            ..language = language
            ..textSize = TextSize.large;
          await tester.pumpAndSettle();
          expect(find.byType(HomeInviteCard), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    });
  }

  for (final language in [
    AppLanguage.pt,
    AppLanguage.en,
    AppLanguage.es,
    AppLanguage.fr,
  ]) {
    for (final kind in AppInviteKind.values) {
      testWidgets('cabe com texto grande: ${language.name} ${kind.name}', (
        tester,
      ) async {
        calmAnimations(tester);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.view.physicalSize = const Size(320, 568);
        await finish(
          tester,
          FakeInvite(kind),
          settings: {'ludo.textSize': 'large'},
        );
        AppScope.peek(tester.element(find.byType(EndOverlay)))!
                .settings
                .language =
            language;
        await tester.pumpAndSettle();
        expect(find.text(language.strings.notNow), findsOneWidget);
        tester.view.physicalSize = const Size(640, 320);
        await tester.pumpAndSettle();
        expect(find.text(language.strings.notNow), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
