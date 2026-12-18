import 'package:material_ui/material_ui.dart';

import '../game/game_setup.dart';
import 'app_scope.dart';
import 'app_settings.dart';
import 'game_screen.dart';
import 'local_setup_sheet.dart';

/// Tela inicial: escolha do modo de jogo.
///
/// "Continuar partida" aparece quando há uma partida salva. "Jogo local" abre
/// a seleção de jogadores; "Online" fica visível, mas desabilitado, para
/// marcar o espaço reservado na arquitetura. No canto, o botão de tema.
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
        child: Stack(
          children: [
            LayoutBuilder(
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
            const Positioned(top: 4, right: 4, child: _ThemeButton()),
          ],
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
  LocalGameSetup? _setup;

  Future<void> _play(GameScreen screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    // Ao voltar, a partida salva pode ter mudado (ou acabado).
    if (mounted) setState(() {});
  }

  Future<void> _openLocal(LocalGameSetup initial) async {
    final setup = await showLocalSetupSheet(context, initial: initial);
    if (setup == null || !mounted) return;
    setState(() => _setup = setup);
    final saves = AppScope.of(context).saves;
    await _play(GameScreen(setup: setup, saves: saves));
  }

  @override
  Widget build(BuildContext context) {
    final saves = AppScope.of(context).saves;
    final saved = saves.load();
    final initial = _setup ?? saved?.setup ?? LocalGameSetup.standard;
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
        if (saved != null) ...[
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: () => _play(GameScreen(resume: saved, saves: saves)),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Continuar partida'),
            ),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          height: 52,
          child: saved == null
              ? FilledButton(
                  onPressed: () => _openLocal(initial),
                  child: const Text('Jogo local'),
                )
              : FilledButton.tonal(
                  onPressed: () => _openLocal(initial),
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

/// Alterna o tema: automático (segue o sistema), claro ou escuro.
class _ThemeButton extends StatelessWidget {
  const _ThemeButton();

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final mode = settings.themeMode;
        return IconButton(
          tooltip: 'Tema: ${mode.label}',
          onPressed: settings.cycleTheme,
          icon: Icon(mode.icon),
        );
      },
    );
  }
}
