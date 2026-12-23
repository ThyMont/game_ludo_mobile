/// Entrada só para gerar o protótipo web do tutorial: não salva nada, então
/// cada abertura é como a primeira vez. Não vai para o app.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ludo/audio/platform_sound_player.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([]);
  // ?boardStyle=wood&language=fr&themeMode=dark&textSize=large
  final store = MemoryStore({
    'ludo.language': 'pt',
    for (final e in Uri.base.queryParameters.entries) 'ludo.${e.key}': e.value,
  });
  runApp(LudoApp(store: store, soundPlayer: createPlatformSoundPlayer()));
}
