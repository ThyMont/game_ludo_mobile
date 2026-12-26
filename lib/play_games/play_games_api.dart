import 'package:flutter/services.dart';
import 'package:games_services/games_services.dart';

/// O que o app usa do Google Play Games. Separado do pacote para os testes
/// não precisarem de um celular. Os métodos podem falhar (sem internet, sem
/// login): quem chama trata.
abstract interface class PlayGamesApi {
  /// A pessoa já entrou? O Play Games entra sozinho quando o app abre.
  Future<bool> isSignedIn();

  /// Pede para entrar, com a tela do Google. Só depois de um toque.
  Future<void> signIn();

  Future<void> unlock(String id);

  /// Avança uma conquista com etapas. Nunca diminui o que já tinha.
  Future<void> setSteps(String id, int steps);

  Future<void> showAchievements();

  /// O progresso salvo na nuvem ou null se ainda não há nenhum. Falha (e não
  /// devolve null) quando não deu para conferir.
  Future<String?> load();

  Future<void> save(String data, {required String description});
}

/// Play Games de verdade, no Android.
class PluginPlayGamesApi implements PlayGamesApi {
  const PluginPlayGamesApi();

  static const _saveName = 'vludo-progress';
  static const _cover = 'assets/play_games/cover.png';

  @override
  Future<bool> isSignedIn() => GameAuth.isSignedIn;

  @override
  Future<void> signIn() => GameAuth.signIn(ignoreImages: true);

  @override
  Future<void> unlock(String id) =>
      Achievements.unlock(achievement: Achievement(androidID: id));

  @override
  Future<void> setSteps(String id, int steps) => Achievements.setSteps(
    achievement: Achievement(androidID: id, steps: steps),
  );

  @override
  Future<void> showAchievements() => Achievements.showAchievements();

  @override
  Future<String?> load() async {
    // A lista diz se o arquivo existe: sem ela, "não existe" e "sem internet"
    // dariam o mesmo erro, e o app poderia gravar por cima do que não viu.
    final saves = await SaveGame.getSavedGames(
      forceRefresh: true,
      ignoreImages: true,
    );
    if (saves == null) throw StateError('sem a lista de jogos salvos');
    if (!saves.any((s) => s.name == _saveName)) return null;
    final data = await SaveGame.loadGame(name: _saveName);
    if (data == null) throw StateError('jogo salvo ilegível');
    return data;
  }

  @override
  Future<void> save(String data, {required String description}) async {
    final cover = await rootBundle.load(_cover);
    await SaveGame.saveGame(
      name: _saveName,
      data: data,
      description: description,
      coverImage: cover.buffer.asUint8List(
        cover.offsetInBytes,
        cover.lengthInBytes,
      ),
    );
  }
}
