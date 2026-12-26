import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;

import '../achievements/achievements.dart';
import '../progress/profile.dart';
import '../progress/progress.dart';
import '../storage/key_value_store.dart';
import 'cloud_merge.dart';
import 'play_games_api.dart';
import 'play_games_ids.dart';

/// Como está o progresso na nuvem, para a tela do perfil.
enum CloudStatus { off, syncing, saved, failed, conflict }

/// O progresso que está na nuvem quando a pessoa precisa escolher.
class CloudCopy {
  const CloudCopy(this.data, this.progress);
  final Map<String, Object?> data;
  final PlayerProgress progress;
}

/// Liga o app ao Google Play Games: conquistas e progresso na nuvem.
///
/// Tudo é extra: sem login, sem internet ou com erro do Google, o jogo segue
/// igual, e o que não foi enviado vai na próxima vez.
class PlayGamesService extends ChangeNotifier {
  PlayGamesService({
    required this._api,
    required this._ids,
    required this._store,
    required this._progress,
    required this._profile,
  }) {
    _progress.onChanged = sync;
    _profile.addListener(sync);
  }

  static const cloudKey = 'ludo.playGames.cloud';

  final PlayGamesApi _api;
  final Map<Achievement, String> _ids;
  final KeyValueStore _store;
  final ProgressStore _progress;
  final ProfileStore _profile;

  bool _connected = false;
  bool _busy = false;
  bool _again = false;
  bool _disposed = false;
  CloudStatus _cloud = CloudStatus.off;
  CloudCopy? _conflict;

  /// Quantas etapas de cada conquista já foram enviadas desde que o app abriu.
  final Map<Achievement, int> _sent = {};

  bool get connected => _connected;
  CloudStatus get cloud => _cloud;

  /// O que está na nuvem, quando não dá para juntar com o do aparelho.
  CloudCopy? get conflict => _conflict;

  /// Salvar o progresso na nuvem: ligado até a pessoa desligar.
  bool get cloudEnabled => _store.read(cloudKey) != 'false';

  /// Confere se o Play Games já entrou sozinho. Não mostra nada na tela.
  Future<void> start() async {
    if (await _attempt(_api.isSignedIn) ?? false) await _onSignedIn();
  }

  /// Entrar, depois de a pessoa tocar no botão. Devolve se deu certo.
  Future<bool> connect() async {
    await _attempt(_api.signIn);
    if (!(await _attempt(_api.isSignedIn) ?? false)) return false;
    await _onSignedIn();
    return true;
  }

  Future<void> _onSignedIn() async {
    _connected = true;
    _notify();
    await sync();
  }

  /// Abre a lista de conquistas do Google. Devolve se abriu.
  Future<bool> showAchievements() async {
    await sync();
    return await _attempt(() async {
          await _api.showAchievements();
          return true;
        }) ??
        false;
  }

  Future<void> setCloudEnabled(bool enabled) async {
    await _store.write(cloudKey, '$enabled');
    if (!enabled) {
      _conflict = null;
      _cloud = CloudStatus.off;
    }
    _notify();
    await sync();
  }

  /// Envia o que mudou. Chamado quando uma partida termina e quando o perfil
  /// muda; uma chamada durante outra só pede mais uma volta.
  Future<void> sync() async {
    if (!_connected || _disposed) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        await _syncAchievements();
        await _syncCloud();
      } while (_again && !_disposed);
    } finally {
      _busy = false;
    }
  }

  Future<void> _syncAchievements() async {
    for (final MapEntry(key: a, value: id) in _ids.entries) {
      final steps = a.stepsOf(_progress.progress);
      if (steps == 0 || steps == _sent[a]) continue;
      final ok = await _attempt(() async {
        await (a.incremental ? _api.setSteps(id, steps) : _api.unlock(id));
        return true;
      });
      if (ok ?? false) _sent[a] = steps;
    }
  }

  Future<void> _syncCloud() async {
    if (!cloudEnabled) return;
    if (_conflict == null) _setCloud(CloudStatus.syncing);
    try {
      final raw = await _api.load();
      if (_disposed || !cloudEnabled) return;
      if (raw == null) {
        if (_progress.progress.games > 0) await _upload();
        return _setCloud(CloudStatus.saved);
      }
      final data = (jsonDecode(raw) as Map).cast<String, Object?>();
      final cloud = Backup.read(data);
      // De uma versão mais nova do app, por exemplo: não gravar por cima.
      if (cloud == null) return _setCloud(CloudStatus.failed);
      final decision = compareWithCloud(
        localProfile: _profile.profile,
        local: _progress.progress,
        cloudProfile: cloud.profile,
        cloud: cloud.progress,
      );
      _conflict = null;
      switch (decision) {
        case CloudDecision.nothing:
          break;
        case CloudDecision.upload:
          await _upload();
        case CloudDecision.restore:
          Backup.restore(data, _profile, _progress);
          // As conquistas do que acabou de chegar.
          _again = true;
        case CloudDecision.ask:
          _conflict = CloudCopy(data, cloud.progress);
          return _setCloud(CloudStatus.conflict);
      }
      _setCloud(CloudStatus.saved);
    } on Object {
      if (_conflict == null) _setCloud(CloudStatus.failed);
    }
  }

  /// Resolve a escolha: fica o deste aparelho ou o da nuvem. O outro é
  /// substituído.
  Future<void> resolveConflict({required bool keepDevice}) async {
    final copy = _conflict;
    if (copy == null || _busy) return;
    _busy = true;
    try {
      if (keepDevice) {
        await _upload();
      } else {
        Backup.restore(copy.data, _profile, _progress);
      }
      _conflict = null;
      _setCloud(CloudStatus.saved);
    } on Object {
      // Sem internet: a escolha continua na tela para tentar de novo.
      _notify();
    } finally {
      _busy = false;
    }
    await sync();
  }

  Future<void> _upload() {
    final p = _progress.progress;
    return _api.save(
      jsonEncode(Backup.export(_profile, _progress)),
      // Aparece no app do Play Games; números valem em qualquer idioma.
      description: 'V-Ludo · ${p.xp} XP',
    );
  }

  void _setCloud(CloudStatus status) {
    if (cloudEnabled) _cloud = status;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Roda uma chamada ao Google sem deixar a falha atrapalhar o jogo.
  Future<T?> _attempt<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Object catch (e) {
      debugPrint('Play Games: $e');
      return null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _progress.onChanged = null;
    _profile.removeListener(sync);
    super.dispose();
  }
}

/// O Play Games existe só no app Android dos jogadores e só depois de
/// configurado. Na web, no iPhone e no V-Ludo Dev, devolve null.
PlayGamesApi? createPlayGamesApi() {
  if (kIsWeb || playGamesAchievementIds.isEmpty) return null;
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  return appFlavor == 'prod' ? const PluginPlayGamesApi() : null;
}
