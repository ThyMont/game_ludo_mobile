import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import 'about_screen.dart';
import 'app_scope.dart';
import 'app_settings.dart';
import 'colors.dart';
import 'style/board_style.dart';

/// Botão de engrenagem que abre as configurações. Fica escondido quando o
/// app não tem configurações disponíveis (ex.: telas isoladas nos testes).
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    return IconButton(
      tooltip: 'Configurações',
      onPressed: () => showSettingsSheet(context, scope.settings),
      icon: const Icon(Icons.settings_outlined),
    );
  }
}

Future<void> showSettingsSheet(BuildContext context, AppSettings settings) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SettingsSheet(settings: settings),
  );
}

/// Configurações do app. As mudanças valem na hora e ficam salvas.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final palette = context.palette;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Configurações',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 20),
                _SectionTitle('Tema', color: palette.mutedInk),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: [
                    for (final mode in ThemeMode.values)
                      ButtonSegment(
                        value: mode,
                        icon: Icon(mode.icon),
                        label: Text(
                          mode.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  selected: {settings.themeMode},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => settings.themeMode = s.first,
                ),
                const SizedBox(height: 20),
                _SectionTitle('Estilo do tabuleiro', color: palette.mutedInk),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final (i, id) in BoardStyleId.values.indexed) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _StyleOption(
                          id: id,
                          selected: settings.boardStyle == id,
                          onTap: () => settings.boardStyle = id,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                _SectionTitle('Som', color: palette.mutedInk),
                const SizedBox(height: 4),
                VolumeControl(
                  label: 'Música',
                  icon: Icons.music_note_outlined,
                  mutedIcon: Icons.music_off_outlined,
                  value: settings.musicVolume,
                  onChanged: (v) => settings.musicVolume = v,
                ),
                VolumeControl(
                  label: 'Efeitos sonoros',
                  icon: Icons.volume_up_outlined,
                  mutedIcon: Icons.volume_off_outlined,
                  value: settings.soundVolume,
                  onChanged: (v) => settings.soundVolume = v,
                ),
                const SizedBox(height: 12),
                _SectionTitle('Sobre', color: palette.mutedInk),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline),
                  title: Text('Sobre o ${AppInfo.name}'),
                  subtitle: const Text(
                    'Versão ${AppInfo.version}, regras e créditos',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    final navigator = Navigator.of(context);
                    navigator.pop();
                    navigator.push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AboutScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Cartão de um estilo de tabuleiro: miniatura, nome e "Em breve" para os
/// que ainda não estão prontos.
class _StyleOption extends StatelessWidget {
  const _StyleOption({
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final BoardStyleId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (colors, background) = id.preview;
    final card = Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? palette.accent : palette.gridLine,
          width: selected ? 2.5 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 3,
                crossAxisSpacing: 3,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final c in [colors[0], colors[1], colors[3], colors[2]])
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: c,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            id.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          Text(
            id.available ? (selected ? 'Em uso' : ' ') : 'Em breve',
            style: TextStyle(fontSize: 11, color: palette.mutedInk),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: id.available,
      label: 'Estilo ${id.label}${id.available ? '' : ', em breve'}',
      excludeSemantics: true,
      child: Opacity(
        opacity: id.available ? 1 : 0.45,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: id.available ? onTap : null,
          child: card,
        ),
      ),
    );
  }
}

/// Volume de 0 a [AppSettings.maxVolume] no formato "ícone  nome  – 7 +".
/// No zero, o ícone vira a versão riscada (sem som).
class VolumeControl extends StatelessWidget {
  const VolumeControl({
    super.key,
    required this.label,
    required this.icon,
    required this.mutedIcon,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final IconData mutedIcon;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    const max = AppSettings.maxVolume;
    final muted = value == 0;
    final lower = label.toLowerCase();
    return Semantics(
      label: label,
      value: muted ? 'sem som' : '$value de $max',
      increasedValue: value < max ? '${value + 1} de $max' : null,
      decreasedValue: value > 0
          ? (value == 1 ? 'sem som' : '${value - 1} de $max')
          : null,
      onIncrease: value < max ? () => onChanged(value + 1) : null,
      onDecrease: value > 0 ? () => onChanged(value - 1) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            ExcludeSemantics(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: Icon(
                  muted ? mutedIcon : icon,
                  key: ValueKey(muted),
                  color: muted ? palette.mutedInk : palette.ink,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ExcludeSemantics(
                child: Text(label, style: const TextStyle(fontSize: 16)),
              ),
            ),
            IconButton(
              tooltip: 'Diminuir $lower',
              onPressed: value > 0 ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 32,
              child: ExcludeSemantics(
                child: Text(
                  '$value',
                  key: ValueKey('volume-$label'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: muted ? palette.mutedInk : palette.ink,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Aumentar $lower',
              onPressed: value < max ? () => onChanged(value + 1) : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: 0.5,
      ),
    );
  }
}
