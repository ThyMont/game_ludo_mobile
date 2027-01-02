# Servidor do modo online do V-Ludo

Servidor em Dart que cuida das salas e é o juiz da partida: ele rola o dado e
só aceita jogadas que o motor de regras (`packages/vludo_engine`, o mesmo do
app) considera válidas.

## Rodar no PC

Nesta pasta (`server`):

```
dart pub get
dart run bin/server.dart
```

O Dart já vem com o Flutter. Se o comando `dart` não for encontrado, use o
caminho completo, por exemplo
`C:\Users\<você>\AppData\Local\Flutter\flutter\bin\dart.bat`.

Depois abra http://localhost:8080/ em duas abas do navegador: crie a sala numa
e entre com o código na outra. Para testar no celular, use o endereço do PC na
rede Wi-Fi (por exemplo `http://192.168.0.10:8080/`); o Windows pode pedir
para liberar o acesso no firewall.

### O app pelo servidor

Para jogar o modo online do app no navegador (no PC ou no celular, no mesmo
Wi-Fi), gere o build web na raiz do projeto e abra `/app/`:

```
flutter build web --release --base-href /app/ --no-web-resources-cdn
```

Depois: http://localhost:8080/app/ (ou `http://<IP do PC>:8080/app/` no
celular). O app aberto assim já conversa com este servidor. Outra pasta de
build pode ser indicada pela variável `VLUDO_WEB`.

A porta muda com a variável `PORT`. Para parar: `Ctrl+C`.

## Na nuvem (Fly.io): testes e produção

São dois servidores iguais, cada um com uma máquina só (as salas ficam na
memória), na região `iad` (EUA leste; São Paulo não aceita máquinas novas). A
máquina desliga sozinha quando ninguém está jogando, então o de testes quase
não custa nada.

| Ambiente | App no Fly | Config | Endereço |
| --- | --- | --- | --- |
| Testes | `vludo-server-dev` | `fly.dev.toml` | https://vludo-server-dev.fly.dev/app/ e https://dev.vludo.com.br |
| Produção (jogadores) | `vludo-server` | `fly.toml` | https://vludo-server.fly.dev/app/ e https://vludo.com.br |

Os dois usam `server/Dockerfile`, e a imagem leva junto o app (build web),
servido em `/app/`. O app aberto em `/app/` conversa com o servidor que o
entregou.

**Fluxo:** o trabalho do dia a dia vai para a branch `dev` e é publicado no
servidor de testes. Depois de aprovado, junta na `main` e vai para produção.

Publicar, na raiz do projeto (o build web vale para os dois):

```
flutter build web --release --base-href /app/ --no-web-resources-cdn
flyctl deploy -c fly.dev.toml --ha=false --depot=false   # testes
flyctl deploy --ha=false --depot=false                   # produção
```

### Apps de celular (Android)

O Android tem dois sabores, que podem ficar instalados lado a lado:

| Sabor | Nome no celular | Pacote | Servidor |
| --- | --- | --- | --- |
| `dev` | V-Ludo Dev | `com.thymont.ludo.dev` | `wss://vludo-server-dev.fly.dev/ws` |
| `prod` | V-Ludo | `com.thymont.ludo` | `wss://vludo-server.fly.dev/ws` |

No Android o sabor é obrigatório:

```
flutter run --flavor dev
flutter build apk --release --flavor dev
flutter build appbundle --release --flavor prod   # loja
```

Ainda falta configurar os sabores no iOS (precisa de um Mac); por enquanto o
iOS e a web sem `/app/` usam o servidor de produção. Para apontar para outro
servidor, use `--dart-define=VLUDO_SERVER=ws://...`.

Pelo link de teste do claude.ai o online não conecta (a página não pode abrir
conexões com outros endereços); para testar o online no navegador, use o
`/app/` de um dos servidores.

## Testes

```
dart test
```

## Como funciona

- `GET /ws`: conexão WebSocket do jogo, com mensagens em JSON.
- `GET /health`: responde `ok`.
- `GET /play/`: o app (build web), se existir. É o endereço para mandar às
  pessoas: https://vludo.com.br/play.
- `GET /app/`: o mesmo app, no endereço antigo. No domínio, redireciona para
  `/play/`. Em `*.fly.dev`, a página leva
  para o `/play` do domínio com o progresso salvo (`web/mudanca.js`).
  No Android com o app instalado, o `/play` abre o app; `/app/?navegador=1`
  fica sempre no navegador.
  No navegador do Android, a página convida a baixar o app antes de abrir o
  jogo e no fim da partida (`web/convite/`). Sem `VLUDO_STORE_URL`, o convite
  é para o teste fechado; com ela, para a loja.
- `GET /sala/CODIGO`: página do convite. No Android com o app instalado, o
  link abre direto na sala; sem ele, a página oferece jogar no navegador.
- `GET /.well-known/assetlinks.json`: autoriza o app a abrir esses links. Usa
  `VLUDO_ANDROID_PACKAGE` e `VLUDO_ANDROID_SHA256` (`fly.toml` e
  `fly.dev.toml`). Na loja vale o SHA-256 da chave de assinatura do app, que
  está no Play Console, e não o da chave de envio. Confira no celular com
  `adb shell pm get-app-links com.thymont.ludo`.
- `GET /`: página inicial do endereço, da pasta `landing` na raiz do projeto.
- `GET /teste`: página simples de teste (`web/index.html`).

Mensagens que o app envia:

| Mensagem | O que faz |
| --- | --- |
| `{"type":"hello","protocol":2,"build":4}` | Informa a versão do app, logo ao conectar |
| `{"type":"create","name":"Ana","avatar":"blue","players":4}` | Cria uma sala privada de 2 a 4 lugares e entra nela |
| `{"type":"join","code":"K7QX","name":"Bia","avatar":"red"}` | Entra numa sala privada pelo código |
| `{"type":"quick","name":"Ana","avatar":"green"}` | Entra na fila da partida rápida (4 jogadores) |
| `{"type":"resume","code":"K7QX","token":"..."}` | Volta ao lugar depois de cair a conexão |
| `{"type":"start"}` | Quem criou começa sem esperar lotar (mínimo 2) |
| `{"type":"roll"}` | Rola o dado (sorteado no servidor) |
| `{"type":"move","piece":2}` | Move a peça escolhida |
| `{"type":"leave"}` | Sai da sala ou da fila |

`avatar` é a cor do mascote do perfil. Respostas do servidor: `queued` (quantos
estão na fila), `joined` (cor, tipo da sala e token de quem entrou), `room`
(lugares, com apelido, mascote, se a máquina está jogando e se a pessoa
desistiu), `game` (estado, eventos do passo e peças que podem andar), `left` e
`error` (código e mensagem).

### Depois do 1º lugar

Com 3 ou 4 jogadores, a partida segue até sair o 2º lugar. Quem ganhou pode
ficar assistindo. Sair depois do 1º lugar não é desistência: o app guarda a
colocação do momento, a máquina joga até o fim e não dá para voltar. Se só a
máquina ainda disputa o 2º lugar, o servidor encerra a partida na hora.

Os apps anteriores ao protocolo 2 não conhecem essa regra. Se houver um deles
na sala, por o servidor ainda aceitar versões antigas, a partida acaba no 1º
lugar, como antes.

### Atualização obrigatória

Um app abaixo de um dos mínimos do servidor recebe `update_required`, e o app
inteiro passa a mostrar só o aviso para atualizar, também para quem joga
offline. O app confere ao abrir, ao voltar para a frente e a cada 30 s. Uma
partida local em andamento não é interrompida: o aviso vem na volta à tela
inicial. Sem conexão com o servidor, o jogo local segue normal.

São dois mínimos, no `fly.toml` (e no `fly.dev.toml`, para testar):

- `VLUDO_MIN_BUILD`: o número do build, o 4 de "0.1.0 (4)". Use para tornar
  qualquer versão obrigatória.
- `VLUDO_MIN_PROTOCOL`: a versão do online. O app e o servidor aplicam as
  mesmas regras em paralelo. Quando uma mudança faria um app antigo se perder
  numa partida (regra nova, mensagem que mudou de formato), aumente
  `onlineProtocol` em `packages/vludo_engine/lib/src/online_protocol.dart` e
  ponha o mesmo número aqui.

**Ordem:** publique o app na loja, espere ele estar disponível para todos e só
então publique o servidor com o mínimo novo. Ao contrário, as pessoas ficariam
sem jogar e sem ter o que instalar. Para adiar ou desligar a exigência, mude só
a variável (0 aceita todos) e publique o servidor de novo.

As versões até a 0.1.0 (3) não informam o build e só mostram o aviso no modo
online; o jogo local delas continua funcionando. A página de teste em `/teste`
não informa versão e é recusada quando há um mínimo.

A sala começa sozinha quando lota e todos estão conectados. Com 2 jogadores, as cores ficam em cantos
opostos. Quem começa é sorteado, e os turnos seguem o sentido horário.

**Sala privada:** se alguém cai ou sai, a máquina joga por ele depois de 20 s,
até a pessoa voltar com `resume`.

**Sala de espera:** quem perde a conexão antes de a partida começar tem 5
minutos para voltar ao lugar. Tocar em Sair da sala libera o lugar na hora. Se
quem criou a sala cair, quem está conectado há mais tempo pode começar.

**Partida rápida:** sempre 4 jogadores. Se a fila não lotar em 15 s, jogadores
da máquina (apelidos de uma lista, mascote sorteado) completam os lugares.
Tocar em Sair conta como derrota na hora; se a conexão cair, a pessoa tem 20 s
para voltar, senão perde. Quem perdeu assim não volta, e a máquina joga por ele
até o fim.

**Jogador parado:** cada ação tem 15 s (a mensagem `game` traz
`timeLeftMs`, para o app mostrar um contador nos últimos 10 s). Se o tempo
acabar, a máquina faz a jogada. Depois de 3 vezes seguidas, a pessoa fica
ausente e a máquina joga direto; na sala privada ela volta ao tocar em algo, e
na partida rápida isso conta como derrota (mensagem `forfeited`).

As partidas ficam na memória: se o servidor reiniciar, elas se perdem. Sem
ninguém conectado, a partida fica parada, e a sala some depois de 10 minutos.

Ainda não tem: contas (Firebase) e ranking.
