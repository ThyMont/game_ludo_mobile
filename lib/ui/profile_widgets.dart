import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../l10n/nicknames.dart';
import '../l10n/strings.dart';
import '../progress/profile.dart';
import 'brand/logo.dart';
import 'colors.dart';
import 'style/style_colors.dart';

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

/// Abre a caixa de editar apelido e cor; salva no [store] se confirmar.
Future<void> showEditProfile(BuildContext context, ProfileStore store) async {
  final s = context.s;
  final result = await showDialog<(String, PlayerColor)>(
    context: context,
    builder: (_) => _EditProfileDialog(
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

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.profile, required this.name});

  final PlayerProfile profile;

  /// Nome que já aparece no campo (o apelido ou o automático).
  final String name;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.name,
  );
  late PlayerColor _avatar = widget.profile.avatar;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop((_name.text, _avatar));

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = context.palette;
    return AlertDialog(
      title: Text(s.editProfile),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: ProfileAvatar(color: _avatar, size: 96)),
            const SizedBox(height: 16),
            TextField(
              key: const Key('nicknameField'),
              controller: _name,
              maxLength: PlayerProfile.maxNickname,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                labelText: s.nickname,
                hintText: s.nicknameHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              s.avatarColor,
              style: TextStyle(fontSize: 13, color: palette.mutedInk),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final c in PlayerColor.values)
                  _ColorDot(
                    color: c,
                    selected: c == _avatar,
                    onTap: () => setState(() => _avatar = c),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(s.save)),
      ],
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final PlayerColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fill = context.playerColor(color);
    return Semantics(
      button: true,
      selected: selected,
      label: context.s.colorName(color),
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? context.palette.ink : Colors.transparent,
              width: 3,
            ),
          ),
          child: selected
              ? Icon(Icons.check, color: context.onPlayerColor(color), size: 22)
              : null,
        ),
      ),
    );
  }
}
