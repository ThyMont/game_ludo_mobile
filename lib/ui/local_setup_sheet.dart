import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../game/game_setup.dart';
import 'colors.dart';

/// Abre a janela de seleção de jogadores e devolve a configuração escolhida
/// (ou `null` se a pessoa fechar sem iniciar).
Future<LocalGameSetup?> showLocalSetupSheet(
  BuildContext context, {
  LocalGameSetup initial = LocalGameSetup.standard,
}) {
  return showModalBottomSheet<LocalGameSetup>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => LocalSetupSheet(initial: initial),
  );
}

/// Quatro lugares, um por cor. As setas trocam entre Pessoa, Máquina e
/// Vazio. "Iniciar partida" só libera com pelo menos 2 lugares ocupados.
class LocalSetupSheet extends StatefulWidget {
  const LocalSetupSheet({super.key, required this.initial});

  final LocalGameSetup initial;

  @override
  State<LocalSetupSheet> createState() => _LocalSetupSheetState();
}

class _LocalSetupSheetState extends State<LocalSetupSheet> {
  late LocalGameSetup _setup = widget.initial;

  void _change(PlayerColor color, SeatType type) =>
      setState(() => _setup = _setup.withSeat(color, type));

  @override
  Widget build(BuildContext context) {
    final valid = _setup.isValid;
    final palette = context.palette;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Jogo local',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Escolha quem joga em cada cor.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: palette.mutedInk),
            ),
            const SizedBox(height: 16),
            for (final color in PlayerColor.values) ...[
              _SeatSelector(
                color: color,
                type: _setup.seatOf(color),
                onChanged: (type) => _change(color, type),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 4),
            Text(
              valid
                  ? '${_setup.playerCount} jogadores'
                  : 'Escolha pelo menos ${LocalGameSetup.minPlayers} jogadores.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: valid ? palette.mutedInk : palette.error,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: valid
                    ? () => Navigator.of(context).pop(_setup)
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Iniciar partida'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeatSelector extends StatelessWidget {
  const _SeatSelector({
    required this.color,
    required this.type,
    required this.onChanged,
  });

  final PlayerColor color;
  final SeatType type;
  final ValueChanged<SeatType> onChanged;

  @override
  Widget build(BuildContext context) {
    final empty = type == SeatType.empty;
    final palette = context.palette;
    final name = colorName(color);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: empty ? palette.emptySeat : palette.tintOf(color),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: empty ? palette.gridLine : color.color,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 6),
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: empty ? palette.emptyDot : color.color,
              shape: BoxShape.circle,
              border: Border.all(color: palette.pieceBorder, width: 3),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 78,
            child: Text(
              name,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: palette.ink,
              ),
            ),
          ),
          IconButton(
            tooltip: '$name: opção anterior',
            onPressed: () => onChanged(type.previous),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              label: '$name: ${type.label}',
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    seatIcon(type),
                    size: 20,
                    color: empty ? palette.mutedInk : palette.ink,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      type.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: empty ? palette.mutedInk : palette.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: '$name: próxima opção',
            onPressed: () => onChanged(type.next),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

IconData seatIcon(SeatType type) => switch (type) {
  SeatType.human => Icons.person,
  SeatType.bot => Icons.smart_toy_outlined,
  SeatType.empty => Icons.block,
};
