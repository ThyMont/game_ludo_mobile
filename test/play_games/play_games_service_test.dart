import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/achievements/achievements.dart';
import 'package:ludo/play_games/play_games_api.dart';
import 'package:ludo/play_games/play_games_ids.dart';
import 'package:ludo/play_games/play_games_service.dart';
import 'package:ludo/progress/profile.dart';
import 'package:ludo/progress/progress.dart';
import 'package:ludo/storage/key_value_store.dart';

/// O Google de mentira: uma conta, que pode ser usada em vários aparelhos.
class FakePlayGames implements PlayGamesApi {
  bool signedIn = true;
  bool acceptsSignIn = true;
  bool offline = false;
  String? saved;
  int saves = 0;
  final unlocked = <String>[];
  final steps = <String, int>{};

  void _net() {
    if (offline) throw StateError('sem internet');
  }

  @override
  Future<bool> isSignedIn() async => signedIn;

  @override
  Future<void> signIn() async {
    if (!acceptsSignIn) throw StateError('cancelou');
    signedIn = true;
  }

  @override
  Future<void> unlock(String id) async {
    _net();
    unlocked.add(id);
  }

  @override
  Future<void> setSteps(String id, int value) async {
    _net();
    steps[id] = value;
  }

  @override
  Future<void> showAchievements() async => _net();

  @override
  Future<String?> load() async {
    _net();
    return saved;
  }

  @override
  Future<void> save(String data, {required String description}) async {
    _net();
    saves++;
    saved = data;
  }
}

/// Um celular com o jogo.
class Phone {
  Phone(FakePlayGames api) {
    service = PlayGamesService(
      api: api,
      ids: {for (final a in Achievement.values) a: a.name},
      store: store,
      progress: progress,
      profile: profile,
    );
  }

  final store = MemoryStore();
  late final progress = ProgressStore(store);
  late final profile = ProfileStore(store);
  late final PlayGamesService service;

  Future<void> play({int captures = 0, int placement = 2}) async {
    progress.record(
      MatchResult(players: 4, placement: placement, captures: captures),
    );
    await pumpEventQueue();
  }
}

void main() {
  late FakePlayGames google;
  setUp(() => google = FakePlayGames());

  test('sem login, nada é enviado e o jogo segue', () async {
    google.signedIn = false;
    final phone = Phone(google);
    await phone.service.start();
    await phone.play(captures: 1);
    expect(phone.service.connected, isFalse);
    expect(google.unlocked, isEmpty);
    expect(google.saved, isNull);
    expect(phone.progress.progress.games, 1);
  });

  test('entrar depois envia o que já tinha sido jogado', () async {
    google.signedIn = false;
    final phone = Phone(google);
    await phone.service.start();
    await phone.play(captures: 2);
    expect(await phone.service.connect(), isTrue);
    expect(google.unlocked, ['firstMatch', 'firstCapture']);
    expect(google.steps, {'matches25': 1, 'captures100': 2});
    expect(phone.service.cloud, CloudStatus.saved);
    expect(google.saved, isNotNull);
  });

  test('desistir do login não muda nada', () async {
    google
      ..signedIn = false
      ..acceptsSignIn = false;
    final phone = Phone(google);
    expect(await phone.service.connect(), isFalse);
    expect(phone.service.connected, isFalse);
  });

  test('uma conquista não é enviada de novo a cada partida', () async {
    final phone = Phone(google);
    await phone.service.start();
    await phone.play();
    await phone.play();
    expect(google.unlocked, ['firstMatch']);
    expect(google.steps['matches25'], 2);
  });

  test('o que falhou sem internet vai na próxima partida', () async {
    final phone = Phone(google);
    await phone.service.start();
    google.offline = true;
    await phone.play(captures: 1);
    expect(phone.service.cloud, CloudStatus.failed);
    google.offline = false;
    await phone.play();
    expect(google.unlocked, ['firstMatch', 'firstCapture']);
    expect(phone.service.cloud, CloudStatus.saved);
  });

  test('celular novo recebe o progresso e o perfil', () async {
    final old = Phone(google);
    await old.service.start();
    old.profile.update(nickname: 'Thy');
    await old.play(placement: 1);
    await old.play();

    final fresh = Phone(google);
    await fresh.service.start();
    expect(fresh.progress.progress.games, 2);
    expect(fresh.progress.progress.xp, old.progress.progress.xp);
    expect(fresh.profile.profile.nickname, 'Thy');
    expect(fresh.service.cloud, CloudStatus.saved);
  });

  test(
    'dois celulares em sequência: vale quem tem as partidas a mais',
    () async {
      final a = Phone(google);
      await a.service.start();
      await a.play();
      final b = Phone(google);
      await b.service.start();
      await b.play();
      await b.play();
      expect(b.progress.progress.games, 3);
      await a.service.sync();
      expect(a.progress.progress.games, 3);
      expect(a.service.conflict, isNull);
    },
  );

  group('partidas diferentes nos dois lados', () {
    late Phone a;
    late Phone b;
    setUp(() async {
      a = Phone(google);
      await a.service.start();
      await a.play();
      await a.play();
      b = Phone(google);
      await b.play(captures: 7);
      await b.service.start();
    });

    test('nada é apagado sem a pessoa escolher', () async {
      final before = google.saved;
      expect(b.service.cloud, CloudStatus.conflict);
      expect(b.service.conflict!.progress.games, 2);
      await b.play();
      expect(google.saved, before);
      expect(b.progress.progress.games, 2);
      expect(b.service.cloud, CloudStatus.conflict);
    });

    test('fica o do celular', () async {
      await b.service.resolveConflict(keepDevice: true);
      expect(b.service.conflict, isNull);
      expect(b.service.cloud, CloudStatus.saved);
      final saved = Backup.read(
        (jsonDecode(google.saved!) as Map).cast<String, Object?>(),
      );
      expect(saved!.progress.captures, 7);
    });

    test('fica o da nuvem', () async {
      await b.service.resolveConflict(keepDevice: false);
      expect(b.progress.progress.games, 2);
      expect(b.progress.progress.captures, 0);
      expect(b.service.conflict, isNull);
    });

    test('sem internet, a escolha continua na tela', () async {
      google.offline = true;
      await b.service.resolveConflict(keepDevice: true);
      expect(b.service.conflict, isNotNull);
      expect(b.progress.progress.captures, 7);
    });
  });

  test('desligar a nuvem para de salvar, mas não as conquistas', () async {
    final phone = Phone(google);
    await phone.service.start();
    await phone.service.setCloudEnabled(false);
    await phone.play();
    expect(google.saved, isNull);
    expect(google.unlocked, ['firstMatch']);
    expect(phone.service.cloud, CloudStatus.off);
    await phone.service.setCloudEnabled(true);
    expect(google.saved, isNotNull);
  });

  test('não grava por cima de um arquivo que não entende', () async {
    google.saved = '{"format":"vludo-backup","version":99}';
    final phone = Phone(google);
    await phone.play();
    await phone.service.start();
    expect(google.saves, 0);
    expect(phone.service.cloud, CloudStatus.failed);
  });

  test('mudar o apelido atualiza a nuvem', () async {
    final phone = Phone(google);
    await phone.service.start();
    await phone.play();
    phone.profile.update(nickname: 'Nova');
    await pumpEventQueue();
    expect(google.saved, contains('"nickname":"Nova"'));
  });

  test('número do projeto e códigos das conquistas são ligados juntos', () {
    final xml = File('android/app/src/prod/res/values/play_games.xml')
        .readAsStringSync();
    final id = RegExp(r'name="play_games_project_id"[^>]*>(\d+)<')
        .firstMatch(xml)!
        .group(1);
    if (id == '0') {
      expect(playGamesAchievementIds, isEmpty);
    } else {
      expect(playGamesAchievementIds.keys, containsAll(Achievement.values));
      expect(
        playGamesAchievementIds.values.toSet(),
        hasLength(Achievement.values.length),
      );
    }
  });
}
