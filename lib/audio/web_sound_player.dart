import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

import '../ui/style/board_style.dart';
import 'music.dart';
import 'sound_effects.dart';
import 'web_audio_context.dart';

/// Cria o tocador de sons do navegador.
SoundPlayer createPlatformSoundPlayer() => WebAudioSoundPlayer();

/// Cria o tocador de música do navegador.
MusicPlayer createPlatformMusicPlayer() => WebMusicPlayer();

/// Baixa um asset do app; null se falhar.
Future<JSArrayBuffer?> _fetchAsset(String asset) async {
  try {
    final url = ui_web.assetManager.getAssetUrl('assets/$asset');
    final response = await web.window.fetch(url.toJS).toDart;
    return await response.arrayBuffer().toDart;
  } on Object {
    return null;
  }
}

/// Toca os sons pela Web Audio API, com um único contexto de áudio e os
/// arquivos decodificados uma vez só. Assim os passos rápidos das peças
/// tocam sem atraso, inclusive no Chrome do Android (que limita quantos
/// contextos de áudio uma página pode abrir).
///
/// O contexto só é criado no primeiro som, que sempre vem depois de um toque
/// na tela: navegadores e WebViews bloqueiam áudio criado antes disso.
class WebAudioSoundPlayer implements SoundPlayer {
  WebAudioSoundPlayer();

  web.AudioContext? _context;

  /// Arquivos baixados e já decodificados, pelo caminho do asset.
  final Map<String, Future<JSArrayBuffer?>> _files = {};
  final Map<String, web.AudioBuffer> _buffers = {};
  final Set<String> _decoding = {};

  Future<JSArrayBuffer?> _download(String asset) =>
      _files.putIfAbsent(asset, () => _fetchAsset(asset));

  /// Baixa os arquivos do estilo (sem tocar nem criar o contexto de áudio).
  @override
  Future<void> preload(BoardStyleId style) async {
    for (final effect in SoundEffect.values) {
      await _download(soundAsset(effect, style));
    }
    final ctx = _context;
    if (ctx != null) await _decodeStyle(ctx, style);
  }

  Future<void> _decode(web.AudioContext ctx, String asset) async {
    if (_buffers.containsKey(asset) || !_decoding.add(asset)) return;
    try {
      final file = await _download(asset);
      if (file == null) return;
      _buffers[asset] = await ctx.decodeAudioData(file).toDart;
    } on Object {
      // Arquivo que o navegador não entendeu: fica sem esse som.
    } finally {
      _decoding.remove(asset);
    }
  }

  Future<void> _decodeStyle(web.AudioContext ctx, BoardStyleId style) async {
    for (final effect in SoundEffect.values) {
      await _decode(ctx, soundAsset(effect, style));
    }
  }

  @override
  void play(SoundEffect effect, BoardStyleId style, double volume) {
    try {
      final ctx = _context ??= sharedAudioContext();
      if (ctx.state == 'suspended') ctx.resume();
      final buffer = _buffers[soundAsset(effect, style)];
      if (buffer == null) {
        _decodeStyle(ctx, style);
        return;
      }
      final gain = ctx.createGain()..connect(ctx.destination);
      gain.gain.value = volume;
      final source = ctx.createBufferSource()..buffer = buffer;
      source.connect(gain);
      source.start();
    } on Object {
      // Som é enfeite: se falhar, o jogo segue em silêncio.
    }
  }
}

/// Toca a música em loop pela Web Audio API, no mesmo contexto dos efeitos.
/// Cada música só é baixada quando for tocar pela primeira vez.
class WebMusicPlayer implements MusicPlayer {
  WebMusicPlayer();

  final Map<BoardStyleId, Future<web.AudioBuffer?>> _buffers = {};
  web.GainNode? _gain;
  web.AudioBufferSourceNode? _source;
  BoardStyleId? _want;
  BoardStyleId? _playingStyle;
  double _volume = 1;
  bool _paused = false;

  Future<web.AudioBuffer?> _load(BoardStyleId style) =>
      _buffers.putIfAbsent(style, () async {
        final file = await _fetchAsset(musicAsset(style));
        if (file == null) return null;
        try {
          return await sharedAudioContext().decodeAudioData(file).toDart;
        } on Object {
          return null;
        }
      });

  void _stopSource() {
    try {
      _source?.stop();
    } on Object {
      // Já parada.
    }
    _source = null;
    _playingStyle = null;
  }

  Future<void> _start() async {
    final style = _want;
    if (style == null || _paused) return;
    if (_playingStyle == style) return;
    final buffer = await _load(style);
    if (buffer == null || _want != style || _paused) return;
    whenAudioUnlocked(() {
      if (_want != style || _paused || _playingStyle == style) return;
      try {
        final ctx = sharedAudioContext();
        final gain = _gain ??= ctx.createGain()..connect(ctx.destination);
        gain.gain.value = _volume;
        _stopSource();
        final source = ctx.createBufferSource()
          ..buffer = buffer
          ..loop = true
          ..loopStart = musicLoopLead
          ..loopEnd = musicLoopLead + musicLoopSeconds(style);
        source.connect(gain);
        source.start(0, musicLoopLead);
        _source = source;
        _playingStyle = style;
      } on Object {
        // Música é enfeite: se falhar, o jogo segue em silêncio.
      }
    });
  }

  @override
  void play(BoardStyleId style, double volume) {
    _want = style;
    _paused = false;
    setVolume(volume);
    _start();
  }

  @override
  void setVolume(double volume) {
    _volume = volume;
    _gain?.gain.value = volume;
  }

  @override
  void stop() {
    _want = null;
    _stopSource();
  }

  @override
  void pause() {
    _paused = true;
    _stopSource();
  }

  @override
  void resume() {
    _paused = false;
    _start();
  }
}
