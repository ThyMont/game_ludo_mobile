/// Entrada só para gerar o protótipo web do tutorial: não salva nada, então
/// cada abertura é como a primeira vez. Não vai para o app.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'audio/platform_sound_player.dart';
import 'main.dart';
import 'storage/key_value_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([]);
  final store = MemoryStore();
  await store.write('ludo.language', 'pt');
  runApp(LudoApp(store: store, soundPlayer: createPlatformSoundPlayer()));
}
