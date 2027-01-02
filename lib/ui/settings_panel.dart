import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../l10n/strings.dart';
import 'about_screen.dart';
import 'app_scope.dart';
import 'app_settings.dart';
import 'colors.dart';
import 'customize_screen.dart';
import 'feedback.dart';
import 'fit_page.dart';
import 'flag.dart';
import 'fonts.dart';
import 'game_panel.dart';
import 'haptics.dart';
import 'home_art.dart';
import 'style/style_colors.dart';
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
      onPressed: () => showSettingsPanel(context, scope.settings),
      icon: const Icon(Icons.settings_outlined),
    );
  }
}

Future<void> showSettingsPanel(BuildContext context, AppSettings settings) =>
    showGamePanel(context, builder: (_) => SettingsPanel(settings: settings));

/// Configurações do app, num painel por cima do início ou da partida: os
/// volumes e um botão grande para cada opção. As mudanças valem na hora e
/// ficam salvas.
///
/// O painel continua aberto por baixo das telas que ele abre, para o voltar
/// delas cair aqui.
class SettingsPanel extends StatelessWidget {
  const SettingsPanel({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) => _build(context),
  );

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  /// Quem termina o tutorial e quer jogar sai também das configurações.
  Future<void> _learn(BuildContext context) async {
    final navigator = Navigator.of(context);
    final play = await navigator.push(
      MaterialPageRoute<bool>(builder: (_) => const HowToPlayScreen()),
    );
    if (play == true && context.mounted) navigator.pop();
  }

  Widget _build(BuildContext context) {
    final s = context.s;
    final volumes = Column(
      spacing: 10,
      children: [
        VolumeControl(
          label: s.music,
          icon: Icons.music_note_rounded,
          mutedIcon: Icons.music_off_rounded,
          value: settings.musicVolume,
          fallback: AppSettings.defaultMusicVolume,
          onChanged: (v) => settings.musicVolume = v,
        ),
        VolumeControl(
          label: s.soundEffects,
          icon: Icons.volume_up_rounded,
          mutedIcon: Icons.volume_off_rounded,
          value: settings.soundVolume,
          fallback: AppSettings.defaultSoundVolume,
          onChanged: (v) => settings.soundVolume = v,
        ),
      ],
    );
    final tiles = [
      if (Haptics.supported)
        _Tile(
          label: s.vibration,
          value: settings.vibration ? s.vibrationOn : s.vibrationOff,
          color: settings.vibration ? PlayerColor.green : null,
          icon: Icons.vibration_rounded,
          onTap: () {
            settings.vibration = !settings.vibration;
            Haptics.play(settings, Haptic.yourTurn);
          },
        ),
      _Tile(
        label: s.settingsText,
        value: s.textSizeLabel(settings.textSize),
        color: PlayerColor.blue,
        icon: Icons.format_size_rounded,
        onTap: () =>
            settings.textSize = _next(TextSize.values, settings.textSize),
      ),
      // No navegador quem gira é a janela.
      if (!kIsWeb)
        _Tile(
          label: s.settingsRotation,
          value: s.rotationLabel(settings.rotation),
          color: PlayerColor.yellow,
          icon: settings.rotation.icon,
          onTap: () => settings.rotation = _next(
            ScreenRotation.values,
            settings.rotation,
          ),
        ),
      _Tile(
        label: s.languageTitle,
        value: languageShortName(s, settings.language),
        color: PlayerColor.blue,
        picture: LanguageFlag(settings.language, width: 36),
        onTap: () => _pickLanguage(context, settings),
      ),
      _Tile(
        label: s.customize,
        value: s.styleLabel(settings.boardStyle),
        color: PlayerColor.red,
        icon: Icons.palette_rounded,
        onTap: () => _open(context, const CustomizeScreen()),
      ),
      _Tile(
        label: s.howToPlay,
        value: s.settingsTutorial,
        color: PlayerColor.green,
        icon: Icons.menu_book_rounded,
        onTap: () => _learn(context),
      ),
    ];
    final links = Row(
      spacing: 10,
      children: [
        Expanded(
          child: PanelButton(
            label: s.homeFeedback,
            semanticLabel: s.feedback,
            icon: Icons.mail_outline_rounded,
            onTap: () => sendFeedback(context),
          ),
        ),
        Expanded(
          child: PanelButton(
            label: s.about,
            icon: Icons.info_outline_rounded,
            onTap: () => _open(context, const AboutScreen()),
          ),
        ),
      ],
    );
    // Quatro botões (no navegador) ficam em duas linhas iguais.
    final grid = PanelGrid(columns: tiles.length == 4 ? 2 : 3, tiles);
    return GamePanel(
      title: s.settings,
      corner: PanelCorner.close,
      child: isLandscape(context)
          ? SideBySide(gap: 28, align: CrossAxisAlignment.center, [
              Column(spacing: 20, children: [volumes, links]),
              grid,
            ])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                volumes,
                const PanelDivider(),
                grid,
                const SizedBox(height: 14),
                links,
              ],
            ),
    );
  }
}

T _next<T>(List<T> all, T now) => all[(all.indexOf(now) + 1) % all.length];

/// Um botão grande com o nome e a situação embaixo. Sem [color], desligado.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
    this.icon,
    this.picture,
  });

  final String label;
  final String value;
  final PlayerColor? color;
  final IconData? icon;
  final Widget? picture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = this.color;
    final ink = color == null ? Colors.white : context.onPlayerColor(color);
    return HomeTap(
      label: '$label, $value',
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 62,
            padding: const EdgeInsets.only(bottom: 5),
            alignment: Alignment.center,
            decoration: homeButtonBox(
              color == null
                  ? const Color(0xFF6B7183)
                  : context.playerColor(color),
              radius: 20,
              rim: panelRim(context),
            ),
            child: IconTheme.merge(
              data: IconThemeData(color: ink, size: 30),
              child: picture ?? Icon(icon),
            ),
          ),
          const SizedBox(height: 4),
          PanelLabel(label, weight: FontWeight.w800, size: 14),
          PanelLabel(value, size: 13, color: context.palette.mutedInk),
        ],
      ),
    );
  }
}

/// Volume de 0 a [AppSettings.maxVolume]: ícone, nome com a barra, – 7 +.
/// Tocar no ícone tira o som; tocar de novo traz o volume de antes.
class VolumeControl extends StatefulWidget {
  const VolumeControl({
    super.key,
    required this.label,
    required this.icon,
    required this.mutedIcon,
    required this.value,
    required this.fallback,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final IconData mutedIcon;
  final int value;

  /// Volume ao religar o som, quando não se sabe o de antes.
  final int fallback;
  final ValueChanged<int> onChanged;

  @override
  State<VolumeControl> createState() => _VolumeControlState();
}

class _VolumeControlState extends State<VolumeControl> {
  late int _before = widget.value > 0 ? widget.value : widget.fallback;

  void _toggle() {
    if (widget.value > 0) {
      _before = widget.value;
      widget.onChanged(0);
    } else {
      widget.onChanged(_before);
    }
  }

  @override
  Widget build(BuildContext context) {
    final VolumeControl(:label, :value, :onChanged) = widget;
    final palette = context.palette;
    const max = AppSettings.maxVolume;
    final muted = value == 0;
    final s = context.s;
    final on = context.playerColor(PlayerColor.blue);
    return Semantics(
      label: label,
      value: muted ? s.muted : s.volumeOf(value, max),
      increasedValue: value < max ? s.volumeOf(value + 1, max) : null,
      decreasedValue: value > 0
          ? (value == 1 ? s.muted : s.volumeOf(value - 1, max))
          : null,
      onIncrease: value < max ? () => onChanged(value + 1) : null,
      onDecrease: value > 0 ? () => onChanged(value - 1) : null,
      child: Row(
        children: [
          // O desenho é de 40, mas a área de toque é de 48.
          HomeTap(
            label: muted ? s.unmute(label) : s.mute(label),
            tooltip: muted ? s.unmute(label) : s.mute(label),
            radius: 12,
            onTap: _toggle,
            child: SizedBox(
              width: 44,
              height: 48,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: muted ? const Color(0xFF6B7183) : on,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    muted ? widget.mutedIcon : widget.icon,
                    size: 23,
                    color: muted
                        ? Colors.white
                        : context.onPlayerColor(PlayerColor.blue),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  PanelLabel(
                    label,
                    size: 15,
                    weight: FontWeight.w800,
                    alignment: AlignmentDirectional.centerStart,
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: value / max,
                      minHeight: 12,
                      color: palette.accent,
                      backgroundColor: palette.disabledButton,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          PanelRoundButton(
            tooltip: s.decrease(label),
            icon: Icons.remove_rounded,
            onTap: value > 0 ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 40,
            child: ExcludeSemantics(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$value',
                  key: ValueKey('volume-$label'),
                  style: TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: muted ? palette.mutedInk : palette.ink,
                  ),
                ),
              ),
            ),
          ),
          PanelRoundButton(
            tooltip: s.increase(label),
            icon: Icons.add_rounded,
            onTap: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

/// Nome do idioma embaixo do botão, sem o país.
String languageShortName(Strings s, AppLanguage language) =>
    language == AppLanguage.system
    ? s.languageAuto
    : language.nativeName!.split(' (').first;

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
