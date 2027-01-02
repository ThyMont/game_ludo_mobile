import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Versão do pacote instalado, como "0.1.0 (1)": nome e número do build,
/// igual ao que o Play Console mostra. No app de testes sai "0.1.0-dev (1)".
///
/// Vem do próprio pacote (a linha `version` do pubspec.yaml no build), então
/// nunca fica diferente dele. Se não der para ler, volta null e as telas
/// deixam a versão de fora.
Future<String?> readAppVersion() async {
  try {
    final info = await PackageInfo.fromPlatform()
        // No navegador a versão vem pela rede: não segura a abertura.
        .timeout(const Duration(seconds: 2));
    return formatAppVersion(info.version, info.buildNumber);
  } on Object {
    return null;
  }
}

/// Só o número do build ("2" em "0.1.0 (2)"), que o servidor compara com o
/// mínimo dele. null se não der para ler.
Future<int?> readAppBuild() async {
  try {
    final info = await PackageInfo.fromPlatform().timeout(
      const Duration(seconds: 2),
    );
    return int.tryParse(info.buildNumber);
  } on Object {
    return null;
  }
}

@visibleForTesting
String? formatAppVersion(String version, String build) {
  if (version.isEmpty) return null;
  return build.isEmpty ? version : '$version ($build)';
}

/// A versão sem o número do build: "0.1.0 (1)" vira "0.1.0". É a da tela
/// inicial; o número completo fica no Sobre, para os relatos dos testadores.
String shortAppVersion(String version) =>
    version.replaceFirst(RegExp(r' \(\d+\)$'), '');
