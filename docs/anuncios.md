# Anúncios (AdMob)

Os anúncios estão **desligados**. O código está pronto, mas o SDK do AdMob
nem entra no app, então a política de privacidade atual ("sem anúncios")
continua verdadeira.

## O que é segredo e o que não é

Os IDs do AdMob **não são senhas**. Eles vão dentro do app publicado, e
qualquer pessoa consegue ler. Mesmo assim ficam fora do git, para não
aparecerem num repositório público e ninguém usar o seu ID por engano.

Segredo de verdade (nunca no git, nunca no app): a senha da conta Google,
a chave de assinatura do app (`*.jks`, `key.properties`, já ignorados) e
qualquer chave de API de servidor. Nada disso é usado pelos anúncios.

## Onde fica cada ID

| ID | Exemplo | Arquivo (fora do git) | Modelo no git |
|---|---|---|---|
| App no Android (tem `~`) | `ca-app-pub-123…~456…` | `android/local.properties`, linha `admob.appId=…` | — (o arquivo já existe e já é ignorado) |
| App no iPhone (tem `~`) | `ca-app-pub-123…~789…` | `ios/Flutter/Secrets.xcconfig` | `ios/Flutter/Secrets.example.xcconfig` |
| Bloco com recompensa (tem `/`) | `ca-app-pub-123…/111…` | `config/ads.json` | `config/ads.example.json` |
| Liga/desliga | `"ADS_ENABLED": true` | `config/ads.json` | `config/ads.example.json` |

Sem esses arquivos, o app usa os IDs de teste do Google, que mostram
anúncios de exemplo e nunca geram cobrança nem receita.

## Como ligar (quando decidir)

1. No AdMob, crie o app (Android e, depois, iOS) e um bloco "Premiado"
   (rewarded) para cada um.
2. Coloque os IDs nos arquivos da tabela. Para o `config/ads.json`, copie o
   `config/ads.example.json` e troque `ADS_ENABLED` para `true`.
3. No `pubspec.yaml`, adicione `google_mobile_ads: ^9.3.0` (ou a versão mais
   nova) e rode `flutter pub get`.
4. No `analysis_options.yaml`, apague a linha `lib/ads/admob_ad_service.dart`.
5. Em `lib/ads/ad_service.dart`, troque o `return` marcado por
   `return AdMobAdService(c);` e importe `admob_ad_service.dart`.
6. Crie o serviço no `main.dart` (`createAdService()`), chame `start()`
   depois da abertura e mostre o botão "Assistir vídeo" quando
   `rewardedReady` for verdadeiro.
7. Faça o build com o arquivo:
   `flutter build appbundle --flavor prod --dart-define-from-file=config/ads.json`
8. **Antes de publicar:** atualizar a política de privacidade (anúncios,
   internet, ID de publicidade), a seção "Segurança dos dados" e a pergunta
   "Seu app tem anúncios?" na Play Console. No iOS, adicionar os
   `SKAdNetworkItems` ao `Info.plist` e a tela de rastreamento (ATT).

Durante o desenvolvimento, use sempre os IDs de teste ou cadastre o seu
celular como aparelho de teste no AdMob. Clicar nos próprios anúncios reais
pode suspender a conta.

## Remover anúncios (compra)

Ainda não existe. Como hoje só há anúncio com recompensa, que a pessoa
escolhe ver, a compra só faz sentido se um dia entrarem anúncios entre
partidas. Nesse caso, ela entra com o pacote `in_app_purchase`.
