import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/l10n/nicknames.dart';
import 'package:ludo/l10n/strings.dart';
import 'package:ludo/main.dart';
import 'package:ludo/progress/profile.dart';
import 'package:ludo/progress/progress.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/profile_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'game_screen_test.dart' show usePhone;

void main() {
  group('PlayerProfile', () {
    test('o perfil é criado uma vez e o id não muda', () {
      final store = MemoryStore();
      final first = ProfileStore(store).profile;
      expect(first.id, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(first.nickname, '');
      expect(first.avatar, PlayerColor.red);
      expect(store.read(ProfileStore.key), isNotNull);

      final again = ProfileStore(store).profile;
      expect(again.id, first.id);
      expect(again.createdAt, first.createdAt.toUtc());
    });

    test('ids diferentes em aparelhos diferentes', () {
      final a = PlayerProfile.newId(math.Random(1));
      final b = PlayerProfile.newId(math.Random(2));
      expect(a, isNot(b));
    });

    test('apelido e cor ficam salvos', () {
      final store = MemoryStore();
      ProfileStore(store)
          .update(nickname: '  Thy   Monte  ', avatar: PlayerColor.blue);
      final p = ProfileStore(store).profile;
      expect(p.nickname, 'Thy Monte');
      expect(p.avatar, PlayerColor.blue);
    });

    test('apelido longo é cortado', () {
      expect(
        PlayerProfile.cleanNickname('a' * 30).length,
        PlayerProfile.maxNickname,
      );
    });

    test('perfil salvo estragado vira um perfil novo', () {
      final store = MemoryStore({ProfileStore.key: '{nada'});
      expect(ProfileStore(store).profile.id, hasLength(32));
    });
  });

  group('Backup', () {
    test('exporta e restaura perfil e progresso em outro aparelho', () {
      final oldPhone = MemoryStore({
        'ludo.progress': jsonEncode({'xp': 2500, 'games': 30, 'wins': 14}),
      });
      final oldProfile = ProfileStore(oldPhone)
        ..update(nickname: 'Thyago', avatar: PlayerColor.green);
      final oldProgress = ProgressStore(oldPhone);
      final data = jsonDecode(
        jsonEncode(Backup.export(oldProfile, oldProgress)),
      ) as Map<String, Object?>;
      expect(data['format'], Backup.format);

      final newPhone = MemoryStore();
      final profile = ProfileStore(newPhone);
      final progress = ProgressStore(newPhone);
      expect(Backup.restore(data, profile, progress), isTrue);
      expect(profile.profile.id, oldProfile.profile.id);
      expect(profile.profile.nickname, 'Thyago');
      expect(progress.progress.xp, 2500);
      expect(progress.progress.wins, 14);

      // E fica gravado no aparelho novo.
      expect(ProfileStore(newPhone).profile.id, oldProfile.profile.id);
      expect(ProgressStore(newPhone).progress.games, 30);
    });

    test('backup inválido não muda nada', () {
      final store = MemoryStore({
        'ludo.progress': jsonEncode({'xp': 700}),
      });
      final profile = ProfileStore(store)..update(nickname: 'Ana');
      final progress = ProgressStore(store);
      final id = profile.profile.id;
      for (final bad in <Map<String, Object?>>[
        {},
        {'format': 'outro', 'version': 1},
        {'format': Backup.format, 'version': 99, 'profile': {}, 'progress': {}},
        {'format': Backup.format, 'version': 1, 'profile': {}, 'progress': {}},
      ]) {
        expect(Backup.restore(bad, profile, progress), isFalse);
      }
      expect(profile.profile.id, id);
      expect(profile.profile.nickname, 'Ana');
      expect(progress.progress.xp, 700);
    });
  });

  testWidgets('editar apelido e cor no perfil', (tester) async {
    usePhone(tester);
    final store = MemoryStore({'ludo.tutorialSeen': 'true'});
    await tester.pumpWidget(LudoApp(store: store));
    await tester.pumpAndSettle();
    // Apelido automático, como "Peão Veloz 48".
    expect(find.textContaining(RegExp(r'^\S+ \S+ \d\d$')), findsOneWidget);

    await tester.tap(find.textContaining(RegExp(r'^\S+ \S+ \d\d$')));
    await tester.pumpAndSettle();
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.text('Backup na nuvem · Em breve'), findsOneWidget);

    await tester.tap(find.byTooltip('Editar perfil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('nicknameField')), 'Thyago');
    await tester.tap(find.bySemanticsLabel('Azul'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Thyago'), findsOneWidget);
    expect(find.text('Joga de azul'), findsOneWidget);
    final saved = ProfileStore(store).profile;
    expect(saved.nickname, 'Thyago');
    expect(saved.avatar, PlayerColor.blue);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Thyago'), findsOneWidget);

    // O jogo local já abre na cor preferida.
    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();
    expect(find.text('Sua cor preferida já vem escolhida.'), findsOneWidget);
    expect(find.textContaining('Você (Azul)'), findsOneWidget);

    // Trocar aqui vale só para esta partida.
    await tester.tap(find.text('Verde'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Só nesta partida'), findsOneWidget);
    expect(find.textContaining('Você (Verde)'), findsOneWidget);
    expect(ProfileStore(store).profile.avatar, PlayerColor.blue);
  });

  group('apelido automático', () {
    test('é sempre o mesmo para o perfil e cabe em 16 letras', () {
      for (var i = 0; i < 300; i++) {
        final id = 'perfil-$i';
        for (final lang in [
          AppLanguage.pt,
          AppLanguage.en,
          AppLanguage.es,
          AppLanguage.fr,
        ]) {
          final name = autoNickname(lang, id);
          expect(name, autoNickname(lang, id));
          expect(name.length, lessThanOrEqualTo(PlayerProfile.maxNickname));
          expect(name, matches(RegExp(r'^\S+ \S+ \d\d$')));
        }
      }
      expect(
        autoNickname(AppLanguage.pt, 'a'),
        isNot(autoNickname(AppLanguage.pt, 'b')),
      );
    });

    test('perfil sem apelido mostra o automático', () {
      final profile = ProfileStore(MemoryStore()).profile;
      expect(profile.nickname, isEmpty);
      expect(
        displayName(AppLanguage.pt.strings, profile),
        autoNickname(AppLanguage.pt, profile.id),
      );
    });
  });
}
