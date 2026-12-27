import 'dart:convert';

import '../engine.dart';
import '../storage/key_value_store.dart';
import 'game_controller.dart';
import 'game_setup.dart';

/// Tudo o que é preciso para retomar uma partida local de onde parou.
class SavedGame {
  const SavedGame({
    required this.setup,
    required this.state,
    this.history = const [],
    this.lastRoll,
    this.lastRollBy,
  });

  /// Foto da partida conduzida por [controller].
  factory SavedGame.of(LocalGameSetup setup, GameController controller) =>
      SavedGame(
        setup: setup,
        state: controller.state,
        // O controlador guarda o histórico com o mais recente primeiro.
        history: controller.history.reversed.toList(),
        lastRoll: controller.lastRoll,
        lastRollBy: controller.lastRollBy,
      );

  final LocalGameSetup setup;
  final GameState state;

  /// Histórico em ordem cronológica (mais antigo primeiro).
  final List<HistoryEntry> history;
  final int? lastRoll;
  final PlayerColor? lastRollBy;

  Map<String, Object?> toJson() => {
    'version': 1,
    'setup': setup.toJson(),
    'state': state.toJson(),
    'history': [
      for (final e in history) {'color': e.color.name, 'text': e.text},
    ],
    'lastRoll': lastRoll,
    'lastRollBy': lastRollBy?.name,
  };

  factory SavedGame.fromJson(Map<String, Object?> json) {
    final by = json['lastRollBy'] as String?;
    return SavedGame(
      setup: LocalGameSetup.fromJson(json['setup'] as Map<String, Object?>),
      state: GameState.fromJson({
        // As partidas salvas antes guardavam as capturas aqui fora.
        'captures': json['captures'],
        ...json['state'] as Map<String, Object?>,
      }),
      history: [
        for (final e in json['history'] as List)
          HistoryEntry(
            PlayerColor.values.byName((e as Map)['color'] as String),
            e['text'] as String,
          ),
      ],
      lastRoll: json['lastRoll'] as int?,
      lastRollBy: by == null ? null : PlayerColor.values.byName(by),
    );
  }
}

/// Guarda a partida local em andamento (só uma por vez).
class GameSaves {
  GameSaves(this._store);

  static const _key = 'ludo.savedGame';
  final KeyValueStore _store;

  /// Partida salva, ou null se não houver (ou se o dado estiver estragado).
  SavedGame? load() {
    final raw = _store.read(_key);
    if (raw == null) return null;
    try {
      final saved = SavedGame.fromJson(jsonDecode(raw) as Map<String, Object?>);
      return saved.state.isFinished ? null : saved;
    } on Object {
      return null;
    }
  }

  bool get hasSave => load() != null;

  Future<void> save(SavedGame game) => game.state.isFinished
      ? clear()
      : _store.write(_key, jsonEncode(game.toJson()));

  Future<void> clear() => _store.remove(_key);
}
