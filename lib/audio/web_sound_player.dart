import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

import 'sound_effects.dart';

/// Cria o tocador de sons do navegador.
SoundPlayer createPlatformSoundPlayer() => WebAudioSoundPlayer();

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
  final Map<SoundEffect, JSArrayBuffer> _files = {};
  final Map<SoundEffect, web.AudioBuffer> _buffers = {};
  Future<void>? _downloading;
  Future<void>? _decoding;

  /// Baixa os arquivos (sem tocar nem criar o contexto de áudio).
  @override
  Future<void> preload() => _downloading ??= _download();

  Future<void> _download() async {
    for (final effect in SoundEffect.values) {
      try {
        final url = ui_web.assetManager.getAssetUrl(
          'assets/sounds/${effect.name}.wav',
        );
        final response = await web.window.fetch(url.toJS).toDart;
        _files[effect] = await response.arrayBuffer().toDart;
      } on Object {
        // Sem esse som; o jogo segue.
      }
    }
  }

  Future<void> _decode(web.AudioContext ctx) async {
    await preload();
    for (final entry in _files.entries) {
      try {
        _buffers[entry.key] = await ctx.decodeAudioData(entry.value).toDart;
      } on Object {
        // Arquivo que o navegador não entendeu: fica sem esse som.
      }
    }
  }

  @override
  void play(SoundEffect effect) {
    try {
      final ctx = _context ??= web.AudioContext();
      if (ctx.state == 'suspended') ctx.resume();
      final buffer = _buffers[effect];
      if (buffer == null) {
        _decoding ??= _decode(ctx);
        return;
      }
      final source = ctx.createBufferSource()..buffer = buffer;
      source.connect(ctx.destination);
      source.start();
    } on Object {
      // Som é enfeite: se falhar, o jogo segue em silêncio.
    }
  }
}
