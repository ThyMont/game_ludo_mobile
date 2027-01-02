# Versionamento

A versão fica só na linha `version` do `pubspec.yaml`, no formato do Flutter
`nome+build`:

```yaml
version: 0.1.0+4
```

- **Nome** (`0.1.0`, o `versionName` do Android): é o que as pessoas veem, no
  formato MAIOR.MENOR.CORREÇÃO.
- **Build** (`4`, o `versionCode`): a Play Store exige um número maior a cada
  envio. É também o número que o servidor compara com `VLUDO_MIN_BUILD` (veja
  `server/README.md`).

O app mostra os dois juntos: "0.1.0 (4)".

## Quando mudar o nome

| O que mudou | Exemplo |
| --- | --- |
| Só correção de erro | 0.1.0 → 0.1.1 |
| Novidade no jogo | 0.1.1 → 0.2.0 |
| Lançamento público, em produção | 0.2.0 → 1.0.0 |

Se a versão tem correção e novidade, vale a novidade. Ao subir um número, os
da direita voltam a zero.

## Quando mudar o build

Some 1 a cada envio à loja, mesmo que o nome não mude. Ele nunca volta a zero:
depois da 0.1.0+4, uma versão com novidades é a 0.2.0+5.
