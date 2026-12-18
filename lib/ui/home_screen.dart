import 'package:material_ui/material_ui.dart';

import 'game_screen.dart';

/// Tela inicial: escolha do modo de jogo.
///
/// Escolhe de 1 a 3 máquinas e abre a partida; os outros modos ficam visíveis, mas desabilitados, para marcar o espaço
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

class _MenuDeModos extends StatefulWidget {
  @override
  State<_MenuDeModos> createState() => _MenuDeModosState();
}

class _MenuDeModosState extends State<_MenuDeModos> {
  int _botCount = 3;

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
        const SizedBox(height: 40),
        Text(
          'Quantas máquinas?',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 1, label: Text('1')),
            ButtonSegment(value: 2, label: Text('2')),
            ButtonSegment(value: 3, label: Text('3')),
          ],
          selected: {_botCount},
          onSelectionChanged: (value) =>
              setState(() => _botCount = value.single),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => GameScreen(botCount: _botCount),
            ),
          ),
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
