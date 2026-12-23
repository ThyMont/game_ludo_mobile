# Ludo

Protótipo de jogo de ludo em Flutter. Android primeiro; o iOS sai do mesmo código.

## Como rodar no Android

1. Instale o Flutter (versão estável mais recente) seguindo https://docs.flutter.dev/get-started/install/windows
   e o Android Studio (para o SDK do Android e o emulador).
2. Rode `flutter doctor` e resolva o que aparecer em vermelho para Android.
3. Nesta pasta:
   ```
   flutter pub get
   flutter run
   ```
   Com um celular conectado por USB (depuração USB ativada) ou um emulador aberto.

Para rodar os testes: `flutter test`. Se o Windows bloquear o `flutter_tester.exe`
(Smart App Control), rode os testes que não dependem da tela com
`dart test test/engine test/players`. Os testes do motor também rodam dentro de
`packages/vludo_engine` com `dart test`.

Para gerar um APK e instalar direto no celular: `flutter build apk --release`
(o arquivo sai em `build/app/outputs/flutter-apk/app-release.apk`).

Versão para navegador: `flutter build web --no-web-resources-cdn`.

## Estrutura planejada

```
packages/
  vludo_engine/  regras do jogo em Dart puro (sem Flutter), usadas pelo app e pelo servidor
server/     servidor do modo online (salas, dado, validação); ver server/README.md
lib/
  engine/   atalho para o pacote vludo_engine (mantido para os imports antigos)
  players/  interface Jogador: humano, bot e, no futuro, jogador remoto (online)
  game/     controlador da partida (turnos), independente de quem joga
  ui/       telas: inicial e tabuleiro
```

## Etapas

1. Projeto Flutter e tela inicial (feito)
2. Regras do jogo com testes (feito): `lib/engine`
3. Bot e tela do tabuleiro (feito): `lib/players`, `lib/game`, `lib/ui`

## Regras implementadas (`lib/engine`)

Configuráveis em `RuleSet` (`lib/engine/rules.dart`). O padrão é:

- Só sai da base com 1 ou 6.
- Tirar 6 dá outra jogada; três 6 seguidos fazem perder a vez sem mover.
- Cair na casa de um adversário manda as peças dele de volta para a base e dá outra jogada.
- Casas de saída e casas estrela são seguras (sem captura).
- A reta final de cada cor é exclusiva dela; para chegar ao centro precisa do valor exato, e chegar dá outra jogada.
- Vence quem levar as 4 peças ao centro.
