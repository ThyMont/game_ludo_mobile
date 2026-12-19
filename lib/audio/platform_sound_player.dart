/// Escolhe os tocadores de sons e de música da plataforma: Web Audio no navegador,
/// audioplayers no Android e no iOS.
library;

export 'native_sound_player.dart'
    if (dart.library.js_interop) 'web_sound_player.dart'
    show createPlatformSoundPlayer, createPlatformMusicPlayer;
