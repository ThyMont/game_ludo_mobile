import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

import '../app_info.dart';
import 'about_screen.dart';
import 'app_scope.dart';
import 'app_settings.dart';
import 'colors.dart';
import 'flag.dart';
import 'board_painter.dart';
import 'style/board_style.dart';
import 'fonts.dart';

/// Botão de engrenagem que abre as configurações. Fica escondido quando o
/// app não tem configurações disponíveis (ex.: telas isoladas nos testes).
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    return IconButton(
      tooltip: context.s.settings,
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
        final s = context.s;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.settings,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                _SectionTitle(s.theme, color: palette.mutedInk),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: [
                    for (final mode in ThemeMode.values)
                      ButtonSegment(
                        value: mode,
                        icon: Icon(mode.icon),
                        label: Text(
                          s.themeLabel(mode),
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
                _SectionTitle(s.textSizeTitle, color: palette.mutedInk),
                const SizedBox(height: 8),
                SegmentedButton<TextSize>(
                  segments: [
                    for (final size in TextSize.values)
                      ButtonSegment(
                        value: size,
                        icon: Text(
                          'A',
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontFamily: AppFonts.title,
                            fontWeight: FontWeight.w600,
                            fontSize: 12 + 4.0 * size.index,
                          ),
                        ),
                        label: Text(
                          s.textSizeLabel(size),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  selected: {settings.textSize},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => settings.textSize = s.first,
                ),
                const SizedBox(height: 20),
                _SectionTitle(s.boardStyle, color: palette.mutedInk),
                const SizedBox(height: 8),
                // Três por linha, para as miniaturas não ficarem
                // pequenas demais com muitos estilos.
                for (final (r, row) in _rows(
                  BoardStyleId.values.where((id) => id.listed).toList(),
                  3,
                ).indexed) ...[
                  if (r > 0) const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final (i, id) in row.indexed) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: id == null
                              ? const SizedBox()
                              : _StyleOption(
                                  id: id,
                                  selected: settings.boardStyle == id,
                                  onTap: () => settings.boardStyle = id,
                                ),
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                _SectionTitle(s.sound, color: palette.mutedInk),
                const SizedBox(height: 4),
                VolumeControl(
                  label: s.music,
                  icon: Icons.music_note_outlined,
                  mutedIcon: Icons.music_off_outlined,
                  value: settings.musicVolume,
                  onChanged: (v) => settings.musicVolume = v,
                ),
                VolumeControl(
                  label: s.soundEffects,
                  icon: Icons.volume_up_outlined,
                  mutedIcon: Icons.volume_off_outlined,
                  value: settings.soundVolume,
                  onChanged: (v) => settings.soundVolume = v,
                ),
                const SizedBox(height: 12),
                _SectionTitle(s.languageTitle, color: palette.mutedInk),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: LanguageFlag(settings.language),
                  title: Text(languageName(s, settings.language)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _pickLanguage(context, settings),
                ),
                const SizedBox(height: 4),
                _SectionTitle(s.about, color: palette.mutedInk),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline),
                  title: Text(s.aboutApp(AppInfo.name)),
                  subtitle: Text(s.versionRulesCredits(AppInfo.version)),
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
          // Miniatura do tabuleiro de verdade, com as texturas do estilo.
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: BoardPainter(boardStyleFor(id), palette),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              context.s.styleLabel(id),
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              id.available
                  ? (selected ? context.s.inUse : ' ')
                  : context.s.comingSoon,
              maxLines: 1,
              style: TextStyle(fontSize: 11, color: palette.mutedInk),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: id.available,
      label: context.s.styleSemantics(
        context.s.styleLabel(id),
        available: id.available,
      ),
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
    final s = context.s;
    return Semantics(
      label: label,
      value: muted ? s.muted : s.volumeOf(value, max),
      increasedValue: value < max ? s.volumeOf(value + 1, max) : null,
      decreasedValue: value > 0
          ? (value == 1 ? s.muted : s.volumeOf(value - 1, max))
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
              tooltip: s.decrease(label),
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
                    fontFamily: AppFonts.title,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: muted ? palette.mutedInk : palette.ink,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: s.increase(label),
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

/// Nome do idioma na lista: "Automático (Português)" mostra qual o celular
/// escolheu; os outros aparecem no próprio idioma.
String languageName(Strings s, AppLanguage language) =>
    language == AppLanguage.system
    ? '${s.languageAuto} '
          '(${AppLanguage.system.strings.language.nativeName!.split(' (').first})'
    : language.nativeName!;

Future<void> _pickLanguage(BuildContext context, AppSettings settings) =>
    showDialog<void>(
      context: context,
      builder: (context) {
        final s = context.s;
        return SimpleDialog(
          title: Text(s.languageTitle),
          children: [
            for (final language in AppLanguage.values)
              ListTile(
                leading: LanguageFlag(language),
                title: Text(languageName(s, language)),
                trailing: settings.language == language
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  settings.language = language;
                  Navigator.of(context).pop();
                },
              ),
          ],
        );
      },
    );

/// Divide [items] em linhas de [perRow], completando a última com null.
List<List<T?>> _rows<T>(List<T> items, int perRow) => [
  for (var i = 0; i < items.length; i += perRow)
    [for (var k = i; k < i + perRow; k++) k < items.length ? items[k] : null],
];
