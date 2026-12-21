import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../l10n/strings.dart';
import 'colors.dart';
import 'fonts.dart';

/// Política de privacidade, no idioma escolhido.
///
/// O mesmo texto vai para a página pública exigida pela Play Store.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = context.s;
    final sections = s.privacySections(
      app: AppInfo.name,
      author: AppInfo.author,
      email: AppInfo.contactEmail,
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: s.back,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      s.privacyPolicy,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppFonts.title,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.privacyUpdated,
                          style: TextStyle(
                            fontSize: 13,
                            color: palette.mutedInk,
                          ),
                        ),
                        for (final (title, body) in sections) ...[
                          const SizedBox(height: 18),
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: TextStyle(
                                fontFamily: AppFonts.title,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: palette.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            body,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.45,
                              color: palette.ink,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
