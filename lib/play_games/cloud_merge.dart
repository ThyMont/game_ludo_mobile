import 'dart:convert';

import '../progress/profile.dart';
import '../progress/progress.dart';

/// O que fazer com o progresso do aparelho e o da nuvem.
enum CloudDecision {
  /// Já estão iguais.
  nothing,

  /// O aparelho está na frente: gravar na nuvem.
  upload,

  /// A nuvem está na frente (ex.: celular novo): trazer para o aparelho.
  restore,

  /// Cada um tem partidas que o outro não tem: a pessoa escolhe.
  ask,
}

/// Decide comparando as partidas, e não o relógio: nenhum lado é trocado
/// sozinho se isso apagar uma partida.
CloudDecision compareWithCloud({
  required PlayerProfile localProfile,
  required PlayerProgress local,
  required PlayerProfile cloudProfile,
  required PlayerProgress cloud,
}) {
  final sameProgress = jsonEncode(local.toJson()) == jsonEncode(cloud.toJson());
  final sameProfile =
      jsonEncode(localProfile.toJson()) == jsonEncode(cloudProfile.toJson());
  if (sameProgress && sameProfile) return CloudDecision.nothing;
  if (local.games == 0 && cloud.games > 0) return CloudDecision.restore;
  if (cloud.games == 0) return CloudDecision.upload;
  final localHasCloud = _continues(local, cloud);
  final cloudHasLocal = _continues(cloud, local);
  // As mesmas partidas: vale o apelido, a cor ou o tutorial mais novo, que é
  // o do aparelho em uso.
  if (localHasCloud) return CloudDecision.upload;
  if (cloudHasLocal) return CloudDecision.restore;
  return CloudDecision.ask;
}

/// [a] é a continuação de [b]: tem a última partida de [b] e, depois dela,
/// exatamente as que faltam.
bool _continues(PlayerProgress a, PlayerProgress b) {
  if (a.games < b.games) return false;
  if (b.history.isEmpty) return false;
  final last = jsonEncode(b.history.last.toJson());
  final extra = a.games - b.games;
  final index = a.history.length - 1 - extra;
  return index >= 0 && jsonEncode(a.history[index].toJson()) == last;
}
