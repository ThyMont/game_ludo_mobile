# Assinatura e pacote da Play Store

O V-Ludo usa a **assinatura de apps do Google Play**: o Google guarda a chave
que assina o app instalado nos celulares, e nós assinamos o pacote enviado com
uma **chave de envio** (upload key). Se a chave de envio se perder, dá para
pedir uma nova pelo suporte do Play Console.

## Criar a chave de envio (uma vez)

No PowerShell (a senha é pedida pelo próprio comando e não fica no histórico):

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\vludo-chave" | Out-Null
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v `
  -keystore "$env:USERPROFILE\vludo-chave\upload-keystore.jks" `
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Guarde `upload-keystore.jks` e a senha em dois lugares seguros. Nunca coloque
a chave dentro do projeto nem no git.

## Ligar a chave ao projeto

Copie `android/key.properties.example` para `android/key.properties` e
preencha a senha. Esse arquivo está no `.gitignore`. Sem ele, o build de
release usa a chave de debug, que a Play recusa.

## Gerar o pacote (AAB)

1. Atualize `version:` no `pubspec.yaml` seguindo `docs/versionamento.md`. O
   número depois do `+` sempre aumenta: a Play recusa um número repetido.
2. Rode:

```powershell
flutter build appbundle --release --flavor prod
```

O pacote sai em `build/app/outputs/bundle/prodRelease/app-prod-release.aab`.
O sabor `dev` ("V-Ludo Dev") não vai para a loja.
