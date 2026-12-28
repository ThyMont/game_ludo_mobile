import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_info.dart';
import '../l10n/strings.dart';
import '../online/online_strings.dart';
import 'app_scope.dart';
import 'brand/logo.dart';
import 'colors.dart';
import 'style/style_backdrop.dart';

/// Aviso de que esta versão não pode mais ser usada, com o botão da loja.
class UpdateNotice extends StatelessWidget {
  const UpdateNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final o = context.s.online;
    final palette = context.palette;
    // Só a versão dos jogadores está na loja (a web e a de testes, não).
    final inStore =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        appFlavor != 'dev';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.system_update, size: 48, color: palette.mutedInk),
        const SizedBox(height: 14),
        Text(
          o.updateTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          kIsWeb ? o.updateBodyWeb : o.updateBody,
          textAlign: TextAlign.center,
          style: TextStyle(color: palette.mutedInk),
        ),
        if (inStore) ...[
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: () => unawaited(_openStore()),
              child: Text(o.openStore),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openStore() async {
    try {
      await launchUrl(
        Uri.parse(AppInfo.storeUrl),
        mode: LaunchMode.externalApplication,
      );
    } on Object {
      // Sem loja nem navegador: o aviso na tela já diz o que fazer.
    }
  }
}

/// No lugar da tela inicial quando a atualização é obrigatória: não há outro
/// caminho além de atualizar.
class UpdateRequiredScreen extends StatelessWidget {
  const UpdateRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final version = AppScope.of(context).version;
    return Scaffold(
      body: StyleBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const GameWordmark(),
                    const SizedBox(height: 28),
                    const UpdateNotice(),
                    if (version != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        context.s.versionLabel(version),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.palette.mutedInk,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
