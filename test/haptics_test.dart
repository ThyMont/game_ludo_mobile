import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/haptics.dart';

import 'game_screen_test.dart' show usePhone;

void main() {
  late List<Object?> felt;

  void listen(WidgetTester tester) {
    felt = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') felt.add(call.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  testWidgets('cada momento tem a sua força, e desligada não vibra', (
    tester,
  ) async {
    listen(tester);
    final settings = AppSettings(MemoryStore());
    expect(settings.vibration, isTrue);
    for (final h in Haptic.values) {
      Haptics.play(settings, h);
    }
    expect(felt, [
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.heavyImpact',
      'HapticFeedbackType.mediumImpact',
    ]);
    felt.clear();
    settings.vibration = false;
    for (final h in Haptic.values) {
      Haptics.play(settings, h);
    }
    expect(felt, isEmpty);
  });

  testWidgets('dá para desligar nas Configurações e fica guardado', (
    tester,
  ) async {
    listen(tester);
    usePhone(tester);
    final store = MemoryStore({'ludo.tutorialSeen': 'true'});
    await tester.pumpWidget(LudoApp(store: store));
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Vibração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vibração'));
    await tester.pumpAndSettle();
    expect(store.read('ludo.vibration'), 'false');
    expect(AppSettings(store).vibration, isFalse);
    expect(felt, isEmpty);
  });

  testWidgets('vibra na minha vez e no meu dado, e não no dado dos outros', (
    tester,
  ) async {
    listen(tester);
    usePhone(tester);
    await tester.pumpWidget(
      LudoApp(store: MemoryStore({'ludo.tutorialSeen': 'true'})),
    );
    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar partida'));
    for (
      var i = 0;
      i < 400 && find.text('Rolar dado').evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // As máquinas podem ter jogado antes: só a minha vez vibrou.
    expect(felt, ['HapticFeedbackType.mediumImpact']);
    await tester.tap(find.text('Rolar dado'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(felt, hasLength(1)); // ainda girando
    await tester.pump(const Duration(seconds: 2));
    expect(felt[1], 'HapticFeedbackType.lightImpact');
    await tester.tap(find.byTooltip('Voltar ao menu'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5)); // a máquina pensando
  });
}
