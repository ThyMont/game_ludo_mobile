import 'strings.dart';

/// Apelido automático para quem ainda não escolheu um, como "Peão Veloz 48".
///
/// Sai sempre igual para o mesmo [id] (o do perfil), no idioma do app, e
/// cabe nos 16 caracteres de um apelido. Assim ninguém aparece como
/// "Jogador" na mesa e dá para diferenciar as pessoas.
String autoNickname(AppLanguage language, String id) {
  final words = _words[language] ?? _words[AppLanguage.en]!;
  var hash = 0x811c9dc5;
  for (final unit in id.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  final noun = words.nouns[hash % words.nouns.length];
  final adjective = words.adjectives[(hash >> 8) % words.adjectives.length];
  final number = 10 + (hash >> 16) % 90;
  final name = words.adjectiveFirst ? '$adjective $noun' : '$noun $adjective';
  return '$name $number';
}

typedef _Words = ({
  List<String> nouns,
  List<String> adjectives,
  bool adjectiveFirst,
});

// Palavras curtas (até 6 letras) para o apelido caber em 16 caracteres.
const Map<AppLanguage, _Words> _words = {
  AppLanguage.pt: (
    nouns: [
      'Peão',
      'Dado',
      'Tigre',
      'Cometa',
      'Coelho',
      'Trovão',
      'Raio',
      'Gato',
    ],
    adjectives: [
      'Veloz',
      'Feliz',
      'Audaz',
      'Ágil',
      'Bravo',
      'Sábio',
      'Astuto',
      'Alegre',
    ],
    adjectiveFirst: false,
  ),
  AppLanguage.es: (
    nouns: [
      'Peón',
      'Dado',
      'Tigre',
      'Cometa',
      'Conejo',
      'Trueno',
      'Rayo',
      'Gato',
    ],
    adjectives: [
      'Veloz',
      'Feliz',
      'Audaz',
      'Ágil',
      'Bravo',
      'Sabio',
      'Astuto',
      'Alegre',
    ],
    adjectiveFirst: false,
  ),
  AppLanguage.fr: (
    nouns: ['Pion', 'Dé', 'Tigre', 'Lapin', 'Renard', 'Hibou', 'Chat', 'Loup'],
    adjectives: [
      'Rapide',
      'Malin',
      'Joyeux',
      'Agile',
      'Brave',
      'Futé',
      'Sage',
      'Vif',
    ],
    adjectiveFirst: false,
  ),
  AppLanguage.en: (
    nouns: ['Pawn', 'Dice', 'Tiger', 'Comet', 'Bunny', 'Fox', 'Owl', 'Rocket'],
    adjectives: [
      'Swift',
      'Happy',
      'Bold',
      'Brave',
      'Lucky',
      'Clever',
      'Sunny',
      'Quick',
    ],
    adjectiveFirst: true,
  ),
};
