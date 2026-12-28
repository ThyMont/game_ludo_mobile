import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../storage/key_value_store.dart';
import 'progress.dart';

/// Quem joga neste aparelho: um identificador próprio, o apelido e a cor do
/// mascote.
///
/// O [id] é criado na primeira abertura e nunca muda. Ele é a chave para,
/// no futuro, ligar o perfil a uma conta (Google, Apple) e guardar o backup
/// na nuvem: trocar de celular sem perder o progresso.
@immutable
class PlayerProfile {
  const PlayerProfile({
    required this.id,
    required this.createdAt,
    this.nickname = '',
    this.avatar = PlayerColor.red,
    this.character = PieceCharacter.pin,
  });

  /// Apelido mais comprido que isso é cortado.
  static const maxNickname = 16;

  final String id;
  final DateTime createdAt;

  /// Vazio enquanto a pessoa não escolher um.
  final String nickname;

  /// Cor preferida: a do mascote e a que a pessoa usa nas partidas.
  final PlayerColor avatar;

  /// O que a pessoa usa como peça.
  final PieceCharacter character;

  PlayerProfile copyWith({
    String? nickname,
    PlayerColor? avatar,
    PieceCharacter? character,
  }) => PlayerProfile(
    id: id,
    createdAt: createdAt,
    nickname: nickname ?? this.nickname,
    avatar: avatar ?? this.avatar,
    character: character ?? this.character,
  );

  Map<String, Object?> toJson() => {
    'version': 1,
    'id': id,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'nickname': nickname,
    'avatar': avatar.name,
    'character': character.name,
  };

  /// Lê um perfil salvo; devolve null se faltar o essencial.
  static PlayerProfile? fromJson(Map<String, Object?> j) {
    final id = j['id'];
    final created = DateTime.tryParse(j['createdAt'] as String? ?? '');
    if (id is! String || id.isEmpty || created == null) return null;
    return PlayerProfile(
      id: id,
      createdAt: created,
      nickname: cleanNickname(j['nickname'] as String? ?? ''),
      avatar: PlayerColor.values.asNameMap()[j['avatar']] ?? PlayerColor.red,
      character: PieceCharacter.parse(j['character']),
    );
  }

  /// Tira espaços das pontas e corta no tamanho máximo.
  static String cleanNickname(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    return trimmed.length > maxNickname
        ? trimmed.substring(0, maxNickname).trimRight()
        : trimmed;
  }

  /// Identificador aleatório de 128 bits, em hexadecimal.
  static String newId([math.Random? random]) {
    final rng = random ?? math.Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }
}

/// Guarda o perfil no aparelho e avisa as telas quando ele muda.
class ProfileStore extends ChangeNotifier {
  ProfileStore(this._store, {DateTime Function()? clock, math.Random? random})
    : _profile = _load(_store) ?? _create(_store, clock, random);

  static const key = 'ludo.profile';
  final KeyValueStore _store;
  PlayerProfile _profile;

  PlayerProfile get profile => _profile;

  static PlayerProfile? _load(KeyValueStore store) {
    final raw = store.read(key);
    if (raw == null) return null;
    try {
      return PlayerProfile.fromJson(
        (jsonDecode(raw) as Map).cast<String, Object?>(),
      );
    } on Object {
      return null;
    }
  }

  static PlayerProfile _create(
    KeyValueStore store,
    DateTime Function()? clock,
    math.Random? random,
  ) {
    final profile = PlayerProfile(
      id: PlayerProfile.newId(random),
      createdAt: (clock ?? DateTime.now)(),
    );
    store.write(key, jsonEncode(profile.toJson()));
    return profile;
  }

  /// Troca o apelido, a cor preferida ou o personagem.
  void update({
    String? nickname,
    PlayerColor? avatar,
    PieceCharacter? character,
  }) {
    final next = _profile.copyWith(
      nickname: nickname == null ? null : PlayerProfile.cleanNickname(nickname),
      avatar: avatar,
      character: character,
    );
    if (next.nickname == _profile.nickname &&
        next.avatar == _profile.avatar &&
        next.character == _profile.character) {
      return;
    }
    _replace(next);
  }

  void _replace(PlayerProfile profile) {
    _profile = profile;
    _store.write(key, jsonEncode(profile.toJson()));
    notifyListeners();
  }
}

/// Tudo o que a pessoa perderia ao trocar de celular, num pacote só:
/// perfil, progresso, estatísticas e histórico de partidas.
///
/// Ainda não há tela para isso. É o formato que o backup na nuvem (ou um
/// arquivo exportado) vai usar.
abstract final class Backup {
  static const format = 'vludo-backup';
  static const version = 1;

  static Map<String, Object?> export(
    ProfileStore profile,
    ProgressStore progress, {
    DateTime? at,
  }) => {
    'format': format,
    'version': version,
    'exportedAt': (at ?? DateTime.now()).toUtc().toIso8601String(),
    'profile': profile.profile.toJson(),
    'progress': progress.progress.toJson(),
  };

  /// Restaura um pacote de [export]. Devolve false, sem mudar nada, se ele
  /// não for um backup válido.
  static bool restore(
    Map<String, Object?> data,
    ProfileStore profile,
    ProgressStore progress,
  ) {
    if (data['format'] != format) return false;
    final v = data['version'];
    if (v is! int || v > version) return false;
    final savedProfile = data['profile'];
    final savedProgress = data['progress'];
    if (savedProfile is! Map || savedProgress is! Map) return false;
    final p = PlayerProfile.fromJson(savedProfile.cast<String, Object?>());
    if (p == null) return false;
    final PlayerProgress pr;
    try {
      pr = PlayerProgress.fromJson(savedProgress.cast<String, Object?>());
    } on Object {
      return false;
    }
    profile._replace(p);
    progress.replace(pr);
    return true;
  }
}
