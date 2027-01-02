import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../play_games/play_games_service.dart';
import '../play_games/play_games_strings.dart';
import '../progress/progress.dart';
import 'app_scope.dart';
import 'colors.dart';

/// Google Play Games no perfil: entrar, ver conquistas e progresso na nuvem.
class PlayGamesCard extends StatefulWidget {
  const PlayGamesCard({super.key, required this.service});

  final PlayGamesService service;

  @override
  State<PlayGamesCard> createState() => _PlayGamesCardState();
}

class _PlayGamesCardState extends State<PlayGamesCard> {
  bool _waiting = false;

  /// Roda [action] com o botão parado e avisa se não deu certo.
  Future<void> _run(Future<bool> Function() action, String failed) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _waiting = true);
    final ok = await action();
    if (!mounted) return;
    setState(() => _waiting = false);
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(failed)));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.service,
    builder: (context, _) {
      final service = widget.service;
      final palette = context.palette;
      final t = PlayGamesStrings.of(context.s.language);
      final muted = TextStyle(fontSize: 13, color: palette.mutedInk);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.emoji_events_outlined, color: palette.mutedInk),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Google Play Games',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: palette.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!service.connected) ...[
            Text(t.body, style: muted),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _waiting
                  ? null
                  : () => _run(service.connect, t.connectFailed),
              child: Text(t.connect),
            ),
          ] else ...[
            FilledButton.tonal(
              onPressed: _waiting
                  ? null
                  : () => _run(service.showAchievements, t.achievementsFailed),
              child: Text(t.achievements),
            ),
            // O cartão tem fundo próprio, que esconderia o efeito do toque.
            Material(
              type: MaterialType.transparency,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.saveInCloud),
                subtitle: service.conflict != null
                    ? null
                    : Text(switch (service.cloud) {
                        CloudStatus.off => t.off,
                        CloudStatus.syncing => t.syncing,
                        CloudStatus.failed => t.failed,
                        _ => t.saved,
                      }, style: muted),
                value: service.cloudEnabled,
                onChanged: service.setCloudEnabled,
              ),
            ),
            if (service.conflict case final copy?)
              _Choice(service: service, copy: copy, texts: t),
          ],
        ],
      );
    },
  );
}

/// O aparelho e a nuvem têm partidas diferentes: a pessoa escolhe.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.service,
    required this.copy,
    required this.texts,
  });

  final PlayGamesService service;
  final CloudCopy copy;
  final PlayGamesStrings texts;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final local = AppScope.of(context).progress!.progress;
    Widget option(String title, PlayerProgress p, {required bool device}) =>
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton(
            onPressed: () => service.resolveConflict(keepDevice: device),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  Text(title),
                  Text(
                    texts.summary(
                      context.s.levelName(p.level.index),
                      p.games,
                      p.xp,
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: palette.mutedInk),
                  ),
                ],
              ),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          texts.conflictTitle,
          style: TextStyle(fontWeight: FontWeight.w600, color: palette.ink),
        ),
        const SizedBox(height: 2),
        Text(
          texts.conflictBody,
          style: TextStyle(fontSize: 13, color: palette.mutedInk),
        ),
        option(texts.keepDevice, local, device: true),
        option(texts.keepCloud, copy.progress, device: false),
      ],
    );
  }
}
