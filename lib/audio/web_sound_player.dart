import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

import '../ui/style/board_style.dart';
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

  /// Arquivos baixados e já decodificados, pelo caminho do asset.
  final Map<String, Future<JSArrayBuffer?>> _files = {};
  final Map<String, web.AudioBuffer> _buffers = {};
  final Set<String> _decoding = {};

  Future<JSArrayBuffer?> _download(String asset) =>
      _files.putIfAbsent(asset, () async {
        try {
          final url = ui_web.assetManager.getAssetUrl('assets/$asset');
          final response = await web.window.fetch(url.toJS).toDart;
          return await response.arrayBuffer().toDart;
        } on Object {
          return null; // Sem esse som; o jogo segue.
        }
      });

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
  void play(SoundEffect effect, BoardStyleId style) {
    try {
      final ctx = _context ??= web.AudioContext();
      if (ctx.state == 'suspended') ctx.resume();
      final buffer = _buffers[soundAsset(effect, style)];
      if (buffer == null) {
        _decodeStyle(ctx, style);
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
