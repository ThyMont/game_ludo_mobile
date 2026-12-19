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

void main() {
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
