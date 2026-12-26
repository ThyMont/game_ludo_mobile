import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_settings.dart';

import 'game_screen_test.dart' show calmAnimations;

void main() {
  test('começa automática e guarda a escolha', () {
    final store = MemoryStore();
    final settings = AppSettings(store);
    expect(settings.rotation, ScreenRotation.auto);
    settings.rotation = ScreenRotation.portrait;
    expect(AppSettings(store).rotation, ScreenRotation.portrait);
  });

  testWidgets('trocar nas Configurações vale na hora, com a janela aberta', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    Object? last(String method) =>
        calls.lastWhere((c) => c.method == method).arguments;

    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(412, 900) * 2;
    addTearDown(tester.view.reset);
    calmAnimations(tester);
    final store = MemoryStore({'ludo.tutorialSeen': 'true'});
    await tester.pumpWidget(LudoApp(store: store));
    await tester.pumpAndSettle();
    expect(last('SystemChrome.setEnabledSystemUIMode'), contains('edgeToEdge'));

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Paisagem'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paisagem'));
    await tester.pumpAndSettle();
    expect(store.read('ludo.rotation'), 'landscape');
    expect(last('SystemChrome.setPreferredOrientations'), [
      'DeviceOrientation.landscapeLeft',
      'DeviceOrientation.landscapeRight',
    ]);

    // O celular gira com a janela aberta: ela continua, agora com o X.
    tester.view.physicalSize = const Size(900, 412) * 2;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('ROTAÇÃO DA TELA'), findsOneWidget);
    expect(last('SystemChrome.setEnabledSystemUIOverlays'), [
      'SystemUiOverlay.bottom',
    ]);

    await tester.tap(find.text('Retrato'));
    await tester.pumpAndSettle();
    expect(last('SystemChrome.setPreferredOrientations'), [
      'DeviceOrientation.portraitUp',
    ]);
    tester.view.physicalSize = const Size(412, 900) * 2;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('ROTAÇÃO DA TELA'), findsOneWidget);
    await tester.tapAt(const Offset(206, 10));
    await tester.pumpAndSettle();
    expect(find.text('ROTAÇÃO DA TELA'), findsNothing);
  });
}
