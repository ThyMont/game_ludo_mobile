import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';

import 'game_screen_test.dart' show usePhone;

void main() {
  testWidgets('o nível aparece no início e abre "Seu progresso"', (
    tester,
  ) async {
    usePhone(tester);
    final store = MemoryStore({
      'ludo.progress': jsonEncode({
        'xp': 1340,
        'games': 17,
        'wins': 8,
        'modes': {
          '3': {'games': 11, 'wins': 4},
        },
      }),
    });
    await tester.pumpWidget(LudoApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('Aprendiz'), findsOneWidget);
    expect(find.text('1340 XP'), findsOneWidget);

    await tester.tap(find.text('Aprendiz'));
    await tester.pumpAndSettle();
    expect(find.text('Seu progresso'), findsOneWidget);
    expect(find.text('Faltam 285 XP para a próxima estrela'), findsOneWidget);
    expect(find.text('4 de 11  ·  36%'), findsOneWidget);
    expect(find.text('nenhuma ainda'), findsNWidgets(2));
  });
}
