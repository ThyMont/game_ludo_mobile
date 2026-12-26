import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/progress/profile.dart';
import 'package:ludo/progress/progress.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:convert';

import '../game_screen_test.dart' show usePhone;
import 'play_games_service_test.dart' show FakePlayGames;

Future<void> _openProfile(
  WidgetTester tester,
  FakePlayGames? google, {
  int games = 3,
}) async {
  usePhone(tester);
  await tester.pumpWidget(
    LudoApp(
      store: MemoryStore({
        'ludo.progress': jsonEncode({'xp': 90, 'games': games}),
      }),
      playGames: google,
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Iniciante'));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(
    find.text(text),
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('celular novo: o nível da nuvem aparece no início', (
    tester,
  ) async {
    usePhone(tester);
    final other = MemoryStore({
      'ludo.progress': jsonEncode({'xp': 2500, 'games': 40}),
    });
    final google = FakePlayGames()
      ..saved = jsonEncode(
        Backup.export(ProfileStore(other), ProgressStore(other)),
      );
    await tester.pumpWidget(LudoApp(store: MemoryStore(), playGames: google));
    await tester.pumpAndSettle();
    expect(find.text('Estrategista'), findsOneWidget);
  });

  testWidgets('sem Play Games (web), o perfil não muda', (tester) async {
    await _openProfile(tester, null);
    await _scrollTo(tester, 'Backup na nuvem · Em breve');
    expect(find.text('Google Play Games'), findsNothing);
  });

  testWidgets('entrar e ver as opções', (tester) async {
    final google = FakePlayGames()..signedIn = false;
    await _openProfile(tester, google);
    await _scrollTo(tester, 'Entrar');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, 'Progresso salvo');
    expect(find.text('Ver conquistas'), findsOneWidget);
    expect(google.saved, isNotNull);

    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Seu progresso fica só neste celular.'), findsOneWidget);
  });

  testWidgets('login cancelado mostra um aviso', (tester) async {
    final google = FakePlayGames()
      ..signedIn = false
      ..acceptsSignIn = false;
    await _openProfile(tester, google);
    await _scrollTo(tester, 'Entrar');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Não deu para entrar'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });

  testWidgets('partidas diferentes: escolher a nuvem atualiza a tela', (
    tester,
  ) async {
    final other = MemoryStore({
      'ludo.progress': jsonEncode({'xp': 2500, 'games': 40, 'wins': 21}),
    });
    final google = FakePlayGames()
      ..saved = jsonEncode(
        Backup.export(ProfileStore(other), ProgressStore(other)),
      );
    await _openProfile(tester, google);
    await _scrollTo(tester, 'Nuvem');
    expect(find.text('Iniciante · 3 partidas · 90 XP'), findsOneWidget);
    expect(find.text('Estrategista · 40 partidas · 2500 XP'), findsOneWidget);
    await tester.tap(find.text('Nuvem'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, 'Progresso salvo');
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(find.text('Estrategista'), findsWidgets);
    expect(find.text('21'), findsOneWidget);
  });
}
