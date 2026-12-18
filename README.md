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

Para rodar os testes: `flutter test`.

## Estrutura planejada

```
lib/
  engine/   regras do jogo em Dart puro (sem Flutter): tabuleiro, peças, dado, movimentos
  players/  interface Jogador: humano, bot e, no futuro, jogador remoto (online)
  game/     controlador da partida (turnos), independente de quem joga
  ui/       telas: inicial e tabuleiro
```

## Etapas

1. Projeto Flutter e tela inicial (esta etapa)
2. Regras do jogo com testes
3. Bot e tela do tabuleiro
