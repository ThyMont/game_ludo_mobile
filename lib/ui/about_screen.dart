import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../engine.dart';
import 'colors.dart';

/// Tela "Sobre": o que é o jogo, como se joga e créditos.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _rules = [
    'Cada jogador tem 4 peças. Vence quem levar todas ao centro primeiro.',
    'Uma peça só sai da base com um 6.',
    'Tirar 6 dá direito a jogar de novo. Três 6 seguidos fazem perder a vez.',
    'Parar numa casa com peça adversária manda essa peça de volta para a '
        'base e dá outra jogada.',
    'As casas de saída e as estrelas são seguras: ninguém é capturado nelas.',
    'Duas ou mais peças da mesma cor na mesma casa ficam protegidas.',
    'Para entrar no centro é preciso tirar o número exato. Chegar lá também '
        'dá outra jogada.',
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final muted = TextStyle(fontSize: 14, color: palette.mutedInk);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Text(
                    'Sobre',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: 'Voltar',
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
                        Text(
                          'Versão ${AppInfo.version} (protótipo)',
                          textAlign: TextAlign.center,
                          style: muted,
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'O clássico jogo de tabuleiro para 2 a 4 '
                          'jogadores. Jogue contra a máquina ou com amigos '
                          'no mesmo aparelho. O modo online está a caminho.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, height: 1.4),
                        ),
                        const SizedBox(height: 28),
                        _Card(
                          title: 'Como jogar',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final rule in _rules)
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
                        _Card(
                          title: 'Créditos',
                          child: Text(
                            'Desenvolvido por ${AppInfo.author}.\n'
                            'Feito com Flutter.',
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
