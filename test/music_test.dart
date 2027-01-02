import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/audio/music.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/style/board_style.dart';

class _Recorder implements MusicPlayer {
  final log = <String>[];

  @override
  void play(BoardStyleId style, double volume) =>
      log.add('play ${style.name} ${volume.toStringAsFixed(2)}');
  @override
  void setVolume(double volume) => log.add('volume');
  @override
  void stop() => log.add('stop');
  @override
  void pause() => log.add('pause');
  @override
  void resume() => log.add('resume');
}

/// Total de amostras de um Ogg, escrito na última página do arquivo.
int _oggSamples(Uint8List bytes) {
  for (var i = bytes.length - 27; i >= 0; i--) {
    if (String.fromCharCodes(bytes, i, i + 4) == 'OggS') {
      return ByteData.sublistView(bytes).getUint32(i + 6, Endian.little);
    }
  }
  throw StateError('não é um Ogg');
}

void main() {
  test('cada estilo tem a música nos dois formatos, comprimida', () {
    for (final style in BoardStyleId.values) {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final ogg = File('assets/${musicAsset(style)}');
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final mp3 = File('assets/${musicAsset(style)}');
      debugDefaultTargetPlatformOverride = null;

      expect(ogg.path, endsWith('.ogg'));
      expect(mp3.path, endsWith('.mp3'));
      // Sem isto o loop do navegador emendaria no lugar errado.
      expect(_oggSamples(ogg.readAsBytesSync()), musicLoopSamples(style));
      for (final file in [ogg, mp3]) {
        expect(file.lengthSync(), lessThan(400 * 1024), reason: file.path);
      }
    }
  });

  test('volumes antigos: quem desligou fica no zero', () {
    final old = AppSettings(
      MemoryStore({'ludo.music': 'false', 'ludo.sounds': 'false'}),
    );
    expect(old.musicVolume, 0);
    expect(old.soundVolume, 0);
    final fresh = AppSettings(MemoryStore());
    expect(fresh.musicVolume, AppSettings.defaultMusicVolume);
    expect(fresh.soundVolume, AppSettings.defaultSoundVolume);
    fresh.soundVolume = 42;
    expect(fresh.soundVolume, AppSettings.maxVolume);
  });

  test('a música segue o estilo e o volume, e para no zero', () {
    final settings = AppSettings(MemoryStore());
    final player = _Recorder();
    final music = GameMusic(settings, player);
    expect(player.log.single, startsWith('play classic'));

    settings.boardStyle = BoardStyleId.neon;
    expect(player.log.last, startsWith('play neon'));

    settings.musicVolume = 10;
    expect(player.log.last, 'play neon ${musicCeiling.toStringAsFixed(2)}');

    settings.musicVolume = 0;
    expect(player.log.last, 'stop');

    settings.musicVolume = 3;
    expect(player.log.last, startsWith('play neon'));

    music.hide();
    expect(player.log.last, 'pause');
    music.show();
    expect(player.log.last, 'resume');
    music.dispose();
  });

  test('sem música, sair e voltar não toca nada', () {
    final settings = AppSettings(MemoryStore())..musicVolume = 0;
    final player = _Recorder();
    GameMusic(settings, player)
      ..hide()
      ..show();
    expect(player.log, isEmpty);
  });
}
