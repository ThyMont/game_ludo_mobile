import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
// Troca a parte nativa do audioplayers por uma que só conta as chamadas.
// ignore: depend_on_referenced_packages
import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/audio/native_sound_player.dart';
import 'package:ludo/audio/sound_effects.dart';
import 'package:ludo/ui/style/board_style.dart';

/// O som no Android e no iOS não pode acumular trabalho: numa partida são
/// centenas de efeitos, e cada tocador esquecido pergunta a posição do som à
/// parte nativa a cada quadro, até o app travar.
void main() {
  late _FakePlatform platform;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    AudioplayersPlatformInterface.instance = platform = _FakePlatform();
    GlobalAudioplayersPlatformInterface.instance = _FakeGlobal();
    AudioCache.instance = _FakeCache();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('300 passos usam sempre os mesmos poucos tocadores', (
    tester,
  ) async {
    final sounds = AudioSoundPlayer();
    for (var i = 0; i < 300; i++) {
      sounds.play(SoundEffect.step, BoardStyleId.classic, 1);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester);
    expect(platform.count('resume'), 300, reason: 'todos os passos tocam');
    expect(platform.count('create'), lessThanOrEqualTo(3));
  });

  testWidgets('depois dos sons, nada fica rodando a cada quadro', (
    tester,
  ) async {
    final sounds = AudioSoundPlayer();
    for (var i = 0; i < 50; i++) {
      sounds.play(SoundEffect.step, BoardStyleId.classic, 1);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester);
    platform.calls.clear();
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(platform.calls, isEmpty);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('a música não pergunta a posição a cada quadro', (tester) async {
    final music = AudioMusicPlayer()..play(BoardStyleId.classic, 0.5);
    await settle(tester);
    expect(platform.count('resume'), 1);
    platform.calls.clear();
    await settle(tester);
    expect(platform.calls, isEmpty);
    music.stop();
    await settle(tester);
  });

  testWidgets('um som que falha não impede os próximos', (tester) async {
    final sounds = AudioSoundPlayer();
    platform.failNext = 'resume';
    sounds.play(SoundEffect.dice, BoardStyleId.classic, 1);
    await settle(tester);
    sounds.play(SoundEffect.dice, BoardStyleId.classic, 1);
    await settle(tester);
    expect(platform.count('resume'), 2);
  });
}

class _FakeCache extends AudioCache {
  @override
  Future<String> loadPath(String fileName) async => '/$fileName';
}

class _FakeGlobal implements GlobalAudioplayersPlatformInterface {
  @override
  Future<void> init() async {}
  @override
  Future<void> setGlobalAudioContext(AudioContext ctx) async {}
  @override
  Future<void> emitGlobalLog(String message) async {}
  @override
  Future<void> emitGlobalError(String code, String message) async {}
  @override
  Stream<GlobalAudioEvent> getGlobalEventStream() => const Stream.empty();
}

class _FakePlatform extends AudioplayersPlatformInterface {
  final calls = <String>[];
  final _events = <String, StreamController<AudioEvent>>{};
  String? failNext;

  int count(String call) => calls.where((c) => c == call).length;

  Future<void> _call(String name) async {
    calls.add(name);
    if (failNext == name) {
      failNext = null;
      throw Exception('falha de propósito em $name');
    }
  }

  StreamController<AudioEvent> _of(String id) =>
      _events.putIfAbsent(id, StreamController<AudioEvent>.broadcast);

  @override
  Stream<AudioEvent> getEventStream(String playerId) => _of(playerId).stream;

  @override
  Future<void> setSourceUrl(
    String playerId,
    String url, {
    bool? isLocal,
    String? mimeType,
  }) async {
    await _call('setSourceUrl');
    _of(playerId).add(
      const AudioEvent(eventType: AudioEventType.prepared, isPrepared: true),
    );
  }

  @override
  Future<void> create(String playerId) => _call('create');
  @override
  Future<void> dispose(String playerId) => _call('dispose');
  @override
  Future<void> pause(String playerId) => _call('pause');
  @override
  Future<void> stop(String playerId) => _call('stop');
  @override
  Future<void> resume(String playerId) => _call('resume');
  @override
  Future<void> release(String playerId) => _call('release');
  @override
  Future<void> seek(String playerId, Duration position) => _call('seek');
  @override
  Future<void> setBalance(String playerId, double balance) =>
      _call('setBalance');
  @override
  Future<void> setVolume(String playerId, double volume) => _call('setVolume');
  @override
  Future<void> setReleaseMode(String playerId, ReleaseMode releaseMode) =>
      _call('setReleaseMode');
  @override
  Future<void> setPlaybackRate(String playerId, double playbackRate) =>
      _call('setPlaybackRate');
  @override
  Future<void> setSourceBytes(
    String playerId,
    Uint8List bytes, {
    String? mimeType,
  }) => _call('setSourceBytes');
  @override
  Future<void> setAudioContext(String playerId, AudioContext audioContext) =>
      _call('setAudioContext');
  @override
  Future<void> setPlayerMode(String playerId, PlayerMode playerMode) =>
      _call('setPlayerMode');
  @override
  Future<int?> getDuration(String playerId) async {
    await _call('getDuration');
    return null;
  }

  @override
  Future<int?> getCurrentPosition(String playerId) async {
    await _call('getCurrentPosition');
    return null;
  }

  @override
  Future<void> emitLog(String playerId, String message) async {}
  @override
  Future<void> emitError(String playerId, String code, String message) async {}
}
