import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

import '../app_info.dart';
import 'about_screen.dart';
import 'app_scope.dart';
import 'app_settings.dart';
import 'colors.dart';
import 'flag.dart';
import 'customize_screen.dart';
import 'feedback.dart';
import 'fit_page.dart';
import 'fonts.dart';
import 'haptics.dart';
import '../tutorial/tutorial_strings.dart';
import 'tutorial_screen.dart';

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
  return showFitSheet<void>(
    context,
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
        final sheet = FitSheet(
          title: s.settings,
          columns: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.palette_outlined),
                  title: Text(s.customize),
                  subtitle: Text(
                    '${s.themeNamed(s.styleLabel(settings.boardStyle))} · '
                    '${s.theme.toLowerCase()}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    final navigator = Navigator.of(context);
                    navigator.pop();
                    navigator.push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CustomizeScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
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
                const SizedBox(height: 16),
                _SectionTitle(s.languageTitle, color: palette.mutedInk),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: LanguageFlag(settings.language),
                  title: Text(languageName(s, settings.language)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _pickLanguage(context, settings),
                ),
                // No navegador quem gira é a janela.
                if (!kIsWeb) ...[
                  const SizedBox(height: 12),
                  _SectionTitle(s.rotationTitle, color: palette.mutedInk),
                  const SizedBox(height: 8),
                  SegmentedButton<ScreenRotation>(
                    segments: [
                      for (final rotation in ScreenRotation.values)
                        ButtonSegment(
                          value: rotation,
                          icon: Icon(rotation.icon),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(s.rotationLabel(rotation), maxLines: 1),
                          ),
                        ),
                    ],
                    selected: {settings.rotation},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => settings.rotation = s.first,
                  ),
                ],
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                if (Haptics.supported)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(Icons.vibration, color: palette.ink),
                    title: Text(s.vibration),
                    subtitle: Text(s.vibrationInfo),
                    value: settings.vibration,
                    onChanged: (v) {
                      settings.vibration = v;
                      Haptics.play(settings, Haptic.yourTurn);
                    },
                  ),
                const SizedBox(height: 12),
                _SectionTitle(s.about, color: palette.mutedInk),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.help_outline),
                  title: Text(s.howToPlay),
                  subtitle: Text(s.tutorial.settingsInfo),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    final navigator = Navigator.of(context);
                    navigator.pop();
                    navigator.push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HowToPlayScreen(),
                      ),
                    );
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.mail_outline),
                  title: Text(s.feedback),
                  subtitle: Text(s.feedbackInfo),
                  trailing: const Icon(Icons.open_in_new, size: 20),
                  onTap: () => sendFeedback(context),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline),
                  title: Text(s.aboutApp(AppInfo.name)),
                  subtitle: Text(
                    [
                      if (AppScope.of(context).version case final version?)
                        s.versionLabel(version),
                      s.rulesCredits,
                    ].join(' · '),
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
          ],
        );
        if (!isLandscape(context)) return sheet;
        // Deitada sobra pouca altura.
        return ListTileTheme.merge(
          visualDensity: VisualDensity.compact,
          child: sheet,
        );
      },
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
                // Deitada, a lista inteira cabe sem rolar.
                dense: isLandscape(context),
                visualDensity: isLandscape(context)
                    ? VisualDensity.compact
                    : null,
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
