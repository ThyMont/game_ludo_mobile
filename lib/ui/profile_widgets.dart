import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../l10n/nicknames.dart';
import '../l10n/strings.dart';
import '../progress/profile.dart';
import '../players/player.dart';
import 'app_scope.dart';
import 'brand/logo.dart';
import 'board_geometry.dart';
import 'board_view.dart';
import 'colors.dart';
import 'fonts.dart';
import 'style/style_colors.dart';

/// Nome de um jogador na partida: quem joga neste aparelho aparece com o
/// próprio apelido em vez de "Você".
String playerLabel(BuildContext context, Player player) {
  final profile = AppScope.maybeOf(context)?.profile?.profile;
  if (player.isLocalHuman && player.nickname == null && profile != null) {
    return displayName(context.s, profile);
  }
  return context.s.playerName(player);
}

/// Nome para mostrar: o apelido ou, sem ele, um apelido automático (como
/// "Peão Veloz 48"), sempre o mesmo para este perfil.
String displayName(Strings s, PlayerProfile profile) => profile.nickname.isEmpty
    ? autoNickname(s.language, profile.id)
    : profile.nickname;

/// Mascote na cor do perfil, dentro do círculo do estilo.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.color, this.size = 64});

  final PlayerColor color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GameMascot(size: size, color: color),
  );
}

/// Abre a folha de editar o perfil: apelido e cor preferida, com o
/// tabuleiro mostrando como a pessoa vai aparecer nas partidas.
Future<void> showEditProfile(BuildContext context, ProfileStore store) async {
  final s = context.s;
  final result = await showModalBottomSheet<(String, PlayerColor)>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _EditProfileSheet(
      profile: store.profile,
      name: displayName(s, store.profile),
    ),
  );
  if (result case (final nickname, final avatar)) {
    // Manteve o apelido automático: continua automático (segue o idioma).
    final auto = autoNickname(s.language, store.profile.id);
    store.update(
      nickname: nickname.trim() == auto ? '' : nickname,
      avatar: avatar,
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.profile, required this.name});

  final PlayerProfile profile;
  final String name;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.name,
  );
  late PlayerColor _color = widget.profile.avatar;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop((_name.text, _color));

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = context.palette;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.editProfile,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppFonts.title,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('nicknameField'),
              controller: _name,
              maxLength: PlayerProfile.maxNickname,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: s.nickname,
                hintText: s.nicknameHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              s.preferredColor,
              style: TextStyle(
                fontFamily: AppFonts.title,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: palette.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              s.preferredColorInfo,
              style: TextStyle(fontSize: 14, color: palette.mutedInk),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final c in PlayerColor.values)
                  Expanded(
                    child: _PawnOption(
                      color: c,
                      selected: c == _color,
                      onTap: () => setState(() => _color = c),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Center(
              child: SizedBox.square(
                dimension: 212,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: BoardView(
                    key: ValueKey(_color),
                    state: GameState.initial(PlayerColor.values)
                        .copyWith(currentPlayerIndex: _color.index),
                    selectableMoves: const [],
                    onPick: (_) {},
                    quarterTurns: BoardGeometry.quarterTurnsFor(_color),
                    names: {_color: _name.text.trim()},
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: context.playerColor(_color),
                  foregroundColor: context.onPlayerColor(_color),
                  textStyle: const TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(s.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// O mascote numa das cores; o escolhido ganha um anel e o nome em negrito.
class _PawnOption extends StatelessWidget {
  const _PawnOption({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final PlayerColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = context.s.colorName(color);
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? context.playerColor(color)
                      : Colors.transparent,
                  width: 4,
                ),
              ),
              child: ProfileAvatar(color: color, size: 60),
            ),
            const SizedBox(height: 4),
            Text(
              name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
