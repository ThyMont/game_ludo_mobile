import 'package:material_ui/material_ui.dart';

import '../game/game_setup.dart';
import 'game_screen.dart';
import 'local_setup_sheet.dart';

/// Tela inicial: escolha do modo de jogo.
///
/// "Jogo local" abre a seleção de jogadores; "Online" fica visível, mas
/// desabilitado, para marcar o espaço reservado na arquitetura.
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
  /// Última configuração usada, para abrir a janela já como estava.
  LocalGameSetup _setup = LocalGameSetup.standard;

  Future<void> _openLocal() async {
    final setup = await showLocalSetupSheet(context, initial: _setup);
    if (setup == null || !mounted) return;
    setState(() => _setup = setup);
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => GameScreen(setup: setup)));
  }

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
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: _openLocal,
            child: const Text('Jogo local'),
          ),
        ),
        const SizedBox(height: 12),
        const SizedBox(
          height: 52,
          child: OutlinedButton(
            onPressed: null,
            child: Text('Online (em breve)'),
          ),
        ),
      ],
    );
  }
}
