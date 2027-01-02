import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/app_info.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:material_ui/material_ui.dart';

import 'game_screen_test.dart' show calmAnimations, usePhone;

const _beta = ReleasePhase.beta;
const _launch = ReleasePhase.launch;
const _free = [BoardStyleId.classic, BoardStyleId.wood, BoardStyleId.candy];

Future<void> _open(
  WidgetTester tester,
  KeyValueStore store,
  ReleasePhase phase,
) async {
  await tester.pumpWidget(LudoApp(store: store, phase: phase));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byIcon(Icons.palette_rounded));
  await tester.tap(find.byIcon(Icons.palette_rounded));
  await tester.pumpAndSettle();
}

Future<void> _tapTheme(WidgetTester tester, String name) async {
  // O da lista é o último; o nome também aparece na prévia.
  await tester.ensureVisible(find.text(name).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

void main() {
  group('quem pode usar cada tema', () {
    test('no beta, todos; e o aparelho fica marcado', () {
      final store = MemoryStore();
      final settings = AppSettings(store, phase: _beta);
      expect(BoardStyleId.values.every(settings.canUse), isTrue);
      expect(store.read('ludo.betaTester'), 'true');
    });

    test('no lançamento, quem é novo só tem os grátis', () {
      final store = MemoryStore();
      final settings = AppSettings(store, phase: _launch);
      expect(BoardStyleId.values.where(settings.canUse), _free);
      settings.boardStyle = BoardStyleId.elements;
      expect(settings.boardStyle, BoardStyleId.classic);
      expect(store.read('ludo.betaTester'), isNull);
    });

    test('quem passou pelo beta continua com todos e com o tema em uso', () {
      final store = MemoryStore();
      AppSettings(store, phase: _beta).boardStyle = BoardStyleId.dogs;
      final settings = AppSettings(store, phase: _launch);
      expect(BoardStyleId.values.every(settings.canUse), isTrue);
      expect(settings.boardStyle, BoardStyleId.dogs);
    });

    test('tema especial guardado sem a marca volta ao Clássico', () {
      final store = MemoryStore({'ludo.boardStyle': 'elements'});
      expect(
        AppSettings(store, phase: _launch).boardStyle,
        BoardStyleId.classic,
      );
    });
  });

  testWidgets('tocar mostra a prévia e "Usar" ativa o tema', (tester) async {
    usePhone(tester);
    final store = MemoryStore();
    await _open(tester, store, _beta);
    expect(find.text('Usar'), findsNothing);
    expect(find.textContaining('Um presente para quem testa'), findsOneWidget);

    for (final id in BoardStyleId.values.skip(1)) {
      final before = store.read('ludo.boardStyle');
      await _tapTheme(tester, id.label);
      expect(store.read('ludo.boardStyle'), before, reason: 'só prévia');
      await tester.tap(find.text('Usar'));
      await tester.pumpAndSettle();
      expect(store.read('ludo.boardStyle'), id.name);
      expect(find.text('Usar'), findsNothing);
      expect(find.text('Em uso'), findsOneWidget);
    }
  });

  testWidgets('no lançamento, o especial tem cadeado e só mostra a prévia', (
    tester,
  ) async {
    usePhone(tester);
    final store = MemoryStore();
    await _open(tester, store, _launch);
    expect(find.byIcon(Icons.lock), findsNWidgets(3));
    expect(find.textContaining('quase chegando'), findsOneWidget);

    await _tapTheme(tester, 'Elementos');
    expect(find.text('Fogo, terra, ar e água'), findsOneWidget);
    expect(find.text('Usar'), findsNothing);
    expect(find.text('Em breve'), findsOneWidget);
    expect(store.read('ludo.boardStyle'), isNull);
  });

  testWidgets('no lançamento, quem testou não vê cadeado', (tester) async {
    usePhone(tester);
    final store = MemoryStore({'ludo.betaTester': 'true'});
    await _open(tester, store, _launch);
    expect(find.byIcon(Icons.lock), findsNothing);
    expect(find.textContaining('por ter testado'), findsOneWidget);
    await _tapTheme(tester, 'Cães');
    await tester.tap(find.text('Usar'));
    await tester.pumpAndSettle();
    expect(store.read('ludo.boardStyle'), 'dogs');
  });

  testWidgets('o atalho das Configurações abre a tela', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(LudoApp(store: MemoryStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    // Claro e escuro ficam junto dos temas.
    expect(find.text('Escuro'), findsNothing);
    await tester.tap(find.text('Personalizar').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Um presente para quem testa'), findsOneWidget);
    expect(find.text('Configurações'), findsNothing);
    expect(find.text('Escuro'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Configurações'), findsOneWidget);
  });

  testWidgets('setas e arrastar passam por todos os temas, em volta', (
    tester,
  ) async {
    usePhone(tester);
    await _open(tester, MemoryStore(), _beta);
    // O nome aparece na prévia e na lista; a descrição, só na prévia.
    await tester.tap(find.byTooltip('Tema anterior'));
    await tester.pumpAndSettle();
    expect(find.text('Fogo, terra, ar e água'), findsOneWidget);
    await tester.tap(find.byTooltip('Próximo tema'));
    await tester.pumpAndSettle();
    expect(find.text('O ludo de sempre, com relevo'), findsOneWidget);
    await tester.fling(
      find.text('O ludo de sempre, com relevo'),
      const Offset(-150, 0),
      800,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Tabuleiro entalhado'), findsOneWidget);
  });

  // Texto grande, nos 4 idiomas: nada pode estourar.
  for (final lang in ['pt', 'en', 'es', 'fr']) {
    for (final size in const [Size(360, 640), Size(640, 360), Size(412, 900)]) {
      testWidgets('texto grande cabe: $lang $size', (tester) async {
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = size * 3;
        addTearDown(tester.view.reset);
        calmAnimations(tester);
        final store = MemoryStore({
          'ludo.textSize': 'large',
          'ludo.language': lang,
        });
        await _open(tester, store, _launch);
        await tester.ensureVisible(find.byIcon(Icons.lock).last);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.lock).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
