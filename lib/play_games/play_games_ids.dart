import '../achievements/achievements.dart';

/// Códigos que o Play Console dá a cada conquista (começam com `CgkI`).
///
/// Não são segredo: vão dentro do app publicado. Enquanto a lista estiver
/// vazia, o Play Games fica desligado. Para ligar, veja docs/play-games.md; o
/// número do projeto vai em android/app/src/prod/res/values/play_games.xml.
const Map<Achievement, String> playGamesAchievementIds = {};
