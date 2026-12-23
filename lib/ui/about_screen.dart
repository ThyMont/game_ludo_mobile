import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

import '../app_info.dart';
import '../engine.dart';
import 'app_scope.dart';
import 'colors.dart';
import 'fonts.dart';
import 'privacy_screen.dart';

/// Tela "Sobre": o que é o jogo, como se joga e créditos.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final muted = TextStyle(fontSize: 14, color: palette.mutedInk);
    final s = context.s;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    s.about,
                    style: const TextStyle(
                      fontFamily: AppFonts.title,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: s.back,
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.chevron_left),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Logo(),
                        const SizedBox(height: 12),
                        Text(
                          AppInfo.name,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        if (AppScope.maybeOf(context)?.version
                            case final version?)
                          Text(
                            s.versionLabel(version),
                            textAlign: TextAlign.center,
                            style: muted,
                          ),
                        const SizedBox(height: 20),
                        Text(
                          s.aboutBlurb,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 15, height: 1.4),
                        ),
                        const SizedBox(height: 28),
                        _Card(
                          title: s.howToPlay,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final rule in s.rules)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.only(top: 7),
                                        child: _Dot(),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          rule,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Material(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(16),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            leading: const Icon(Icons.privacy_tip_outlined),
                            title: Text(s.privacyPolicy),
                            subtitle: Text(s.privacySubtitle),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const PrivacyScreen(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _Card(
                          title: s.credits,
                          child: Text(
                            s.creditsText(AppInfo.author),
                            style: const TextStyle(fontSize: 14, height: 1.4),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          '© ${AppInfo.year} ${AppInfo.author}',
                          textAlign: TextAlign.center,
                          style: muted,
                        ),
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

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: palette.mutedInk,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: context.palette.mutedInk,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// As quatro cores do jogo num quadrado, como um mini tabuleiro.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    Widget square(Color color, BorderRadius radius) => Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(color: color, borderRadius: radius),
    );
    const r = Radius.circular(12);
    return Center(
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                square(
                  PlayerColor.red.color,
                  const BorderRadius.only(topLeft: r),
                ),
                const SizedBox(width: 4),
                square(
                  PlayerColor.green.color,
                  const BorderRadius.only(topRight: r),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                square(
                  PlayerColor.blue.color,
                  const BorderRadius.only(bottomLeft: r),
                ),
                const SizedBox(width: 4),
                square(
                  PlayerColor.yellow.color,
                  const BorderRadius.only(bottomRight: r),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
