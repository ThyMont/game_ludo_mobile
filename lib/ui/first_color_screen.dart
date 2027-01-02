import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../l10n/strings.dart';
import '../progress/profile.dart';
import 'app_scope.dart';
import 'colors.dart';
import 'fit_page.dart';
import 'fonts.dart';
import 'home_screen.dart';
import 'profile_widgets.dart';
import 'style/style_backdrop.dart';
import 'style/style_colors.dart';
import 'tutorial_screen.dart';

/// Chave que marca que a cor do peão já foi perguntada neste aparelho.
const colorAskedKey = 'ludo.colorAsked';

/// Pergunta a cor só a quem está chegando: quem já jogou, já foi jogar (viu
/// o convite do tutorial) ou já mexeu no perfil não é incomodado.
bool shouldAskColor(AppScope scope) {
  final store = scope.store;
  final profile = scope.profile?.profile;
  return store != null &&
      profile != null &&
      store.read(colorAskedKey) != 'true' &&
      store.read(tutorialSeenKey) != 'true' &&
      profile.nickname.isEmpty &&
      profile.avatar == PlayerColor.red &&
      (scope.progress?.progress.games ?? 0) == 0 &&
      scope.saves.load() == null;
}

/// O que vem depois da abertura: na primeira vez, a escolha da cor do peão;
/// depois, sempre a tela inicial.
class FirstScreen extends StatefulWidget {
  const FirstScreen({super.key});

  @override
  State<FirstScreen> createState() => _FirstScreenState();
}

class _FirstScreenState extends State<FirstScreen> {
  bool? _asking;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _asking ??= shouldAskColor(AppScope.of(context));
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 350),
    child: _asking!
        ? FirstColorScreen(onDone: () => setState(() => _asking = false))
        : const HomeScreen(),
  );
}

/// "Qual é a cor do seu peão?", com uma cor sorteada já marcada: quem não
/// quer escolher só toca no botão, e nem todo mundo começa com a mesma. A
/// resposta é a cor preferida do perfil.
class FirstColorScreen extends StatefulWidget {
  const FirstColorScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<FirstColorScreen> createState() => _FirstColorScreenState();
}

class _FirstColorScreenState extends State<FirstColorScreen> {
  PlayerColor _picked =
      PlayerColor.values[Random().nextInt(PlayerColor.values.length)];

  void _done(ProfileStore profile) {
    final store = AppScope.of(context).store;
    unawaited(Future.sync(() => store?.write(colorAskedKey, 'true')));
    profile.update(avatar: _picked);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final profile = AppScope.of(context).profile!;
    return Scaffold(
      body: StyleBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: profile,
            builder: (context, _) => _content(context, profile),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, ProfileStore profile) {
    final s = context.s;
    final palette = context.palette;
    final color = _picked;
    final wide = isLandscape(context);
    final pawn = Center(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 0.9, end: 1.0).animate(animation),
            child: child,
          ),
        ),
        child: ProfileAvatar(
          key: ValueKey(color),
          color: color,
          size: wide ? 210 : 170,
        ),
      ),
    );
    final question = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.firstColorTitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppFonts.title,
            fontSize: 26,
            fontWeight: FontWeight.w600,
            color: palette.ink,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            for (final c in PlayerColor.values)
              Expanded(
                child: PawnOption(
                  color: c,
                  selected: c == color,
                  onTap: () => setState(() => _picked = c),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          s.firstColorInfo,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: palette.mutedInk),
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 56,
          child: FilledButton(
            onPressed: () => _done(profile),
            style: FilledButton.styleFrom(
              backgroundColor: context.playerColor(color),
              foregroundColor: context.onPlayerColor(color),
              textStyle: const TextStyle(
                fontFamily: AppFonts.title,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(s.firstColorDone),
          ),
        ),
      ],
    );
    return FitPage(
      minWidth: wide ? 640 : 0,
      maxWidth: wide ? 780 : 420,
      padding: const EdgeInsets.all(20),
      child: wide
          ? SideBySide(
              [pawn, question],
              gap: 32,
              flex: const [2, 3],
              align: CrossAxisAlignment.center,
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [pawn, const SizedBox(height: 24), question],
            ),
    );
  }
}
