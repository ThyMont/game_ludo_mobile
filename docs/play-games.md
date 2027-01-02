# Google Play Games

O código está pronto e **desligado**: falta criar o projeto no Play Console e
colar os códigos. Enquanto o número do projeto for `0`, o SDK não é iniciado,
nada vai para o Google e o Perfil mostra "Backup na nuvem · Em breve".

Só o app dos jogadores (`com.thymont.ludo`, sabor `prod`) usa o Play Games. A
versão web, o iPhone e o V-Ludo Dev ficam de fora. O modo online não depende
dele: quem está no app joga com quem está no link normalmente.

## Como funciona

- **Login:** quem já usa o Play Games entra sozinho ao abrir o app. Quem não
  usa não vê convite nenhum; entra pelo botão do Perfil, se quiser.
- **Conquistas:** `lib/achievements/achievements.dart` calcula as 16 a partir
  do progresso guardado no aparelho. Por isso as partidas antigas também
  contam, menos tutorial e partidas online feitos antes desta versão.
- **Nuvem:** ao abrir, ao mudar o perfil e no fim de cada partida, o app
  compara o aparelho com a nuvem pelas partidas (não pelo relógio). Celular
  novo recebe o progresso; se os dois lados têm partidas diferentes, a pessoa
  escolhe no Perfil e nada é apagado antes disso.

## Como ligar

No Play Console, em **Aumentar o número de usuários > Serviços relacionados a
jogos do Google Play > Configuração e gerenciamento > Configuração**:

1. Crie o projeto (o jogo ainda não usa APIs do Google) e configure a tela de
   consentimento OAuth que ele pedir, com os escopos `games` e `games_lite`.
2. Em **Editar propriedades**, ligue **Jogos salvos**. Pode levar até 24 horas
   para valer.
3. Crie a credencial **Android** com o pacote `com.thymont.ludo` e o SHA-1 da
   **chave de assinatura do app**, que está em *Testar e lançar > Configuração
   > Assinatura do app*. Não é o da chave de envio: com ele, o login falha no
   app baixado da loja. Para testar um APK feito no PC, crie outra credencial
   com o SHA-1 da chave que assinou esse APK.
4. Em **Traduções** do projeto, deixe pt-BR como padrão e adicione en-US,
   es-419, es-ES e fr-FR.
5. Em **Conquistas > Importar conquistas**, envie o `conquistas.zip` (veja
   abaixo) e salve como rascunho.
6. Em **Testadores**, adicione as contas ou a faixa de teste fechado.
7. Copie o número do projeto para
   `android/app/src/prod/res/values/play_games.xml` e o código de cada
   conquista (`CgkI…`) para `lib/play_games/play_games_ids.dart`. Os dois não
   são segredo. O teste `play_games_service_test.dart` falha se faltar algum.
8. Aumente a versão e gere o AAB.

**Antes de publicar para os jogadores:**

- Atualize a política pública (repositório `thymont.github.io`) com o texto do
  app e a data do dia.
- Refaça "Segurança dos dados": progresso, conquistas e identidade de jogador
  passam a ser tratados pelo Google Play Games
  (<https://developer.android.com/games/pgs/data-collection>).
- Publique o projeto do Play Games antes da versão do app.

## Ícones, textos e capa

```
flutter test tool/play_games/render_achievements_test.dart
cd build/play_games && zip -j conquistas.zip importar/*
```

Depois de publicada, uma conquista não deve mudar de significado, e a
importação não traduz conquistas que já existem: para isso, edite no console.
