import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../game/game_setup.dart';
import 'colors.dart';
import 'style/style_colors.dart';

/// Abre a janela de nova partida e devolve a configuração escolhida (ou
/// `null` se a pessoa fechar sem iniciar).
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

/// Nova partida: a pessoa escolhe a sua cor e contra quantas máquinas joga.
class LocalSetupSheet extends StatefulWidget {
  const LocalSetupSheet({super.key, required this.initial});

  final LocalGameSetup initial;

  @override
  State<LocalSetupSheet> createState() => _LocalSetupSheetState();
}

class _LocalSetupSheetState extends State<LocalSetupSheet> {
  late PlayerColor _you = widget.initial.you ?? PlayerColor.red;
  late int _opponents = widget.initial.botCount.clamp(1, 3);

  LocalGameSetup get _setup => LocalGameSetup.solo(_you, opponents: _opponents);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final setup = _setup;
    final rivals = [
      for (final c in setup.activeColors)
        if (c != _you) colorName(c),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Nova partida',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 20),
                _Title('Sua cor', color: palette.mutedInk),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final color in PlayerColor.values)
                      _ColorOption(
                        color: color,
                        selected: color == _you,
                        onTap: () => setState(() => _you = color),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                _Title('Máquinas', color: palette.mutedInk),
                const SizedBox(height: 10),
                SegmentedButton<int>(
                  segments: [
                    for (final n in [1, 2, 3])
                      ButtonSegment(
                        value: n,
                        icon: const Icon(Icons.smart_toy_outlined),
                        label: Text('$n'),
                        tooltip: n == 1 ? '1 máquina' : '$n máquinas',
                      ),
                  ],
                  selected: {_opponents},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) =>
                      setState(() => _opponents = s.first),
                ),
                const SizedBox(height: 14),
                Text(
                  'Você (${colorName(_you)}) contra ${_joinNames(rivals)}.\n'
                  'Todos rolam o dado: quem tirar mais começa.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: palette.mutedInk),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 56,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(setup),
                    style: FilledButton.styleFrom(
                      backgroundColor: context.playerColor(_you),
                      foregroundColor: context.onPlayerColor(_you),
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
        ),
      ),
    );
  }
}

String _joinNames(List<String> names) => switch (names.length) {
  0 => '',
  1 => names.single,
  _ => '${names.sublist(0, names.length - 1).join(', ')} e ${names.last}',
};

class _Title extends StatelessWidget {
  const _Title(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
      color: color,
    ),
  );
}

/// Círculo grande de uma cor; a escolhida ganha um anel e um sinal de
/// confirmado.
class _ColorOption extends StatelessWidget {
  const _ColorOption({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final PlayerColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: colorName(color),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 58,
              height: 58,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? context.playerColor(color)
                      : Colors.transparent,
                  width: 3,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.35, -0.45),
                    colors: [
                      Color.lerp(
                        context.playerColor(color),
                        Colors.white,
                        0.3,
                      )!,
                      context.playerColor(color),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: selected
                    ? Icon(
                        Icons.check,
                        color: context.onPlayerColor(color),
                        size: 26,
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              colorName(color),
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ícone de quem ocupa um lugar.
IconData seatIcon(SeatType type) => switch (type) {
  SeatType.human => Icons.person,
  SeatType.bot => Icons.smart_toy_outlined,
  SeatType.empty => Icons.block,
};
