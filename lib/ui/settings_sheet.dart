import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import 'about_screen.dart';
import 'app_scope.dart';
import 'app_settings.dart';
import 'colors.dart';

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
                _SectionTitle('Som', color: palette.mutedInk),
                // Ainda não há música: a chave fica visível para marcar o
                // lugar, mas desabilitada para não prometer o que não existe.
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.music_note_outlined),
                  title: const Text('Música'),
                  subtitle: const Text('Em breve'),
                  value: settings.music,
                  onChanged: null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.volume_up_outlined),
                  title: const Text('Efeitos sonoros'),
                  subtitle: const Text('Movimento das peças'),
                  value: settings.sounds,
                  onChanged: (on) => settings.sounds = on,
                ),
                const SizedBox(height: 12),
                _SectionTitle('Sobre', color: palette.mutedInk),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Sobre o Ludo'),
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
