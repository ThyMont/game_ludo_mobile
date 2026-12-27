import 'dart:convert';

import '../progress/progress.dart';
import '../storage/key_value_store.dart';

/// Resultado de uma partida online que já tem o 1º lugar, mas ainda não
/// acabou. Depois do 1º lugar, sair não é desistir; se o app for fechado
/// antes do fim e não der para voltar, vale a colocação guardada aqui.
abstract final class PendingResult {
  static const _key = 'ludo.online.pending';

  static void save(KeyValueStore store, String room, MatchResult result) =>
      store.write(
        _key,
        jsonEncode({
          'room': room,
          'match': MatchRecord(
            at: DateTime.now(),
            result: result,
            xp: 0,
          ).toJson(),
        }),
      );

  /// O resultado guardado e o código da sala dele (null se não houver).
  static ({String room, MatchResult result})? read(KeyValueStore store) {
    final raw = store.read(_key);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, Object?>;
      return (
        room: json['room']! as String,
        result: MatchRecord.fromJson(json['match']! as Map<String, Object?>)
            .result,
      );
    } on Object {
      return null;
    }
  }

  static void clear(KeyValueStore store) => store.remove(_key);
}
