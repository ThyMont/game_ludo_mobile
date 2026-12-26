import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_info.dart';
import '../l10n/strings.dart';
import 'app_scope.dart';

/// Abre o e-mail da pessoa com a mensagem já endereçada e, no fim, a versão
/// do app e o aparelho. Nada é enviado sem ela: dá para ler e mudar tudo
/// antes. Sem app de e-mail, mostra o endereço para copiar.
Future<void> sendFeedback(BuildContext context) async {
  final s = context.s;
  final version = AppScope.maybeOf(context)?.version;
  final uri = feedbackUri(s, version: version, device: await _deviceName());
  var opened = false;
  try {
    opened = await launchUrl(uri);
  } on Object {
    // Sem app de e-mail: cai no aviso abaixo.
  }
  if (opened || !context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(s.feedback),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.noMailApp),
          const SizedBox(height: 10),
          const SelectableText(
            AppInfo.contactEmail,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.close),
        ),
        FilledButton(
          onPressed: () {
            Clipboard.setData(const ClipboardData(text: AppInfo.contactEmail));
            Navigator.of(context).pop();
          },
          child: Text(s.copyEmail),
        ),
      ],
    ),
  );
}

@visibleForTesting
Uri feedbackUri(Strings s, {String? version, String? device}) {
  final about = [
    [AppInfo.name, ?version].join(' '),
    ?device,
  ].join('\n');
  final fields = {
    'subject': s.feedbackSubject(AppInfo.name),
    'body': '${s.feedbackBody}\n\n\n\n---\n$about\n',
  };
  return Uri(
    scheme: 'mailto',
    path: AppInfo.contactEmail,
    // `queryParameters` trocaria os espaços por "+", que o e-mail mostra.
    query: [
      for (final MapEntry(:key, :value) in fields.entries)
        '$key=${Uri.encodeComponent(value)}',
    ].join('&'),
  );
}

/// Modelo e versão do sistema, como "samsung SM-A546E, Android 16". Se não
/// der para ler, null.
Future<String?> _deviceName() async {
  try {
    final info = DeviceInfoPlugin();
    if (kIsWeb) {
      final web = await info.webBrowserInfo;
      return '${web.browserName.name}, ${web.platform ?? 'web'}';
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final a = await info.androidInfo;
        return '${a.manufacturer} ${a.model}, Android ${a.version.release}';
      case TargetPlatform.iOS:
        final i = await info.iosInfo;
        return '${i.modelName}, iOS ${i.systemVersion}';
      default:
        return null;
    }
  } on Object {
    return null;
  }
}
