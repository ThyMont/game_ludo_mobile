import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:ludo/ui/keep_awake.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final calls = <bool>[];
  late Future<void> Function(bool) original;
  setUp(() {
    calls.clear();
    original = KeepAwake.toggle;
    KeepAwake.toggle = (on) async => calls.add(on);
  });
  tearDown(() => KeepAwake.toggle = original);

  testWidgets('a partida mantém a tela acesa e solta ao sair', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    expect(calls, [true]);
    await tester.pumpWidget(const SizedBox());
    expect(calls, [true, false]);
  });

  testWidgets('sem toques por muito tempo a tela pode apagar; um toque '
      'acende de novo', (tester) async {
    await tester.pumpWidget(const KeepAwake(child: SizedBox.expand()));
    await tester.pump(KeepAwake.idleLimit);
    expect(calls, [true, false]);
    await tester.tapAt(const Offset(50, 50));
    expect(calls, [true, false, true]);
    await tester.pumpWidget(
      const KeepAwake(enabled: false, child: SizedBox.expand()),
    );
    expect(calls, [true, false, true, false]);
  });

  testWidgets('trocar de tela não apaga no meio', (tester) async {
    await tester.pumpWidget(
      const Stack(
        textDirection: TextDirection.ltr,
        children: [
          KeepAwake(child: SizedBox()),
          KeepAwake(child: SizedBox()),
        ],
      ),
    );
    await tester.pumpWidget(
      const Stack(
        textDirection: TextDirection.ltr,
        children: [KeepAwake(child: SizedBox())],
      ),
    );
    expect(calls, [true]);
  });
}
