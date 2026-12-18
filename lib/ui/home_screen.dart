import 'package:material_ui/material_ui.dart';

import 'game_screen.dart';

/// Tela inicial: escolha do modo de jogo.
///
/// "Contra a máquina" abre a partida; os outros modos ficam visíveis, mas desabilitados, para marcar o espaço
/// reservado na arquitetura.
///
/// O [SafeArea] desconta as barras do sistema (barra de status, barra de
/// navegação por gestos ou com os 3 botões, notch). O scroll garante que nada
/// fique cortado em telas baixas ou no modo paisagem.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 48).clamp(
                  0,
                  double.infinity,
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: _MenuDeModos(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuDeModos extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ludo',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displayMedium,
        ),
        const SizedBox(height: 48),
        FilledButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const GameScreen())),
          child: const Text('Jogar contra a máquina'),
        ),
        const SizedBox(height: 12),
        const OutlinedButton(
          onPressed: null,
          child: Text('Multiplayer local (em breve)'),
        ),
        const SizedBox(height: 12),
        const OutlinedButton(onPressed: null, child: Text('Online (em breve)')),
      ],
    );
  }
}
