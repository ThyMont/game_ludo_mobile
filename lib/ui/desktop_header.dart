import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_invite/app_invite.dart';
import '../l10n/strings.dart';
import 'app_scope.dart';
import 'brand/logo.dart';
import 'colors.dart';
import 'flag.dart';
import 'fonts.dart';
import 'settings_sheet.dart';
import 'tutorial_screen.dart';

/// Cabeçalho do jogo no navegador do computador, parecido com o da página
/// pública: o logo, o botão que leva o app para o celular e o idioma. Fica no
/// alto de todas as telas, também na partida, que ocupam o espaço de baixo.
///
/// Na tela inicial, traz também a ajuda e as configurações, que deixam os
/// cantos dela ([HomeCorner]). Numa janela pequena demais, some.
class DesktopHeaderFrame extends StatefulWidget {
  const DesktopHeaderFrame({
    super.key,
    required this.invite,
    required this.child,
  });

  /// O convite do cabeçalho, com para onde o celular vai.
  final HeaderInvite invite;
  final Widget child;

  static const height = 52.0;
  static const _minSize = Size(480, 420);

  @override
  State<DesktopHeaderFrame> createState() => _DesktopHeaderFrameState();
}

class _DesktopHeaderFrameState extends State<DesktopHeaderFrame> {
  /// A tela inicial, enquanto é ela que aparece. Sem `dispose`: ao fechar
  /// tudo, ela ainda avisa que saiu no fim do quadro.
  final _home = ValueNotifier<BuildContext?>(null);

  /// No primeiro quadro, o navegador já procura onde pôr o foco, antes de os
  /// botões terem tamanho, e daria erro.
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final show =
        media.size.width >= DesktopHeaderFrame._minSize.width &&
        media.size.height >= DesktopHeaderFrame._minSize.height;
    // O cabeçalho fica fora do Navigator, e os menus precisam de um Overlay.
    return Overlay.wrap(
      child: Column(
        children: [
          if (show)
            ExcludeFocus(
              excluding: !_ready,
              child: _Header(invite: widget.invite, home: _home),
            ),
          Expanded(
            child: MediaQuery(
              data: show
                  ? media
                        .removePadding(removeTop: true)
                        .copyWith(
                          size: Size(
                            media.size.width,
                            media.size.height - DesktopHeaderFrame.height,
                          ),
                        )
                  : media,
              child: _HeaderScope(
                home: show ? _home : null,
                // Sem isto, as telas esconderiam o cabeçalho do leitor de
                // tela, como fazem com a tela de trás.
                child: Semantics(container: true, child: widget.child),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderScope extends InheritedWidget {
  const _HeaderScope({required this.home, required super.child});

  /// Null: a janela não tem espaço para o cabeçalho.
  final ValueNotifier<BuildContext?>? home;

  @override
  bool updateShouldNotify(_HeaderScope old) => home != old.home;
}

/// Um canto da tela inicial. Com o cabeçalho, o [child] some, porque o botão
/// dele está lá; e é por aqui que o cabeçalho sabe que ela está à mostra.
class HomeCorner extends StatefulWidget {
  const HomeCorner({super.key, required this.child});

  final Widget child;

  @override
  State<HomeCorner> createState() => _HomeCornerState();
}

class _HomeCornerState extends State<HomeCorner> {
  ValueNotifier<BuildContext?>? _home;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final home = context
        .dependOnInheritedWidgetOfExactType<_HeaderScope>()
        ?.home;
    final shown = ModalRoute.isCurrentOf(context) ?? false;
    if (home != _home) _leave();
    _home = home;
    // O cabeçalho já foi montado neste quadro: avisa depois dele.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || home != _home) return;
      if (shown) {
        home?.value = context;
      } else if (home?.value == context) {
        home?.value = null;
      }
    });
  }

  void _leave() {
    final home = _home, me = context;
    if (home == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (home.value == me) home.value = null;
    });
  }

  @override
  void dispose() {
    _leave();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _home == null ? widget.child : const SizedBox.shrink();
}

class _Header extends StatelessWidget {
  const _Header({required this.invite, required this.home});

  final HeaderInvite invite;
  final ValueNotifier<BuildContext?> home;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = context.s;
    return Material(
      color: palette.surface,
      shape: Border(bottom: BorderSide(color: palette.gridLine)),
      child: SizedBox(
        height: DesktopHeaderFrame.height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                // Noutra aba, para não interromper a partida.
                onTap: () => unawaited(
                  launchUrl(
                    invite.link.resolve('/'),
                    webOnlyWindowName: '_blank',
                  ),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: GameWordmark(size: 26),
                ),
              ),
              const Spacer(),
              ValueListenableBuilder(
                valueListenable: home,
                builder: (_, home, _) => home == null
                    ? const SizedBox.shrink()
                    : Row(
                        children: [
                          IconButton(
                            tooltip: s.howToPlay,
                            onPressed: () => Navigator.of(home).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const HowToPlayScreen(),
                              ),
                            ),
                            icon: const Icon(Icons.help_outline),
                          ),
                          IconButton(
                            tooltip: s.settings,
                            onPressed: () => showSettingsSheet(
                              home,
                              AppScope.of(context).settings,
                            ),
                            icon: const Icon(Icons.settings_outlined),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
              ),
              _InviteButton(invite),
              const SizedBox(width: 10),
              const _LanguageButton(),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Testar no Android" ou "Baixar o app": abre a caixa com o QR code, porque
/// o app é instalado no celular.
class _InviteButton extends StatefulWidget {
  const _InviteButton(this.invite);

  final HeaderInvite invite;

  @override
  State<_InviteButton> createState() => _InviteButtonState();
}

class _InviteButtonState extends State<_InviteButton> {
  bool _copied = false;

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: '${widget.invite.link}'));
    } on Object {
      return; // O navegador não deixou: o QR code continua ali.
    }
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = context.palette;
    final store = widget.invite.kind == AppInviteKind.store;
    return MenuAnchor(
      onClose: () {
        if (mounted) setState(() => _copied = false);
      },
      alignmentOffset: const Offset(0, 8),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(palette.surface),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: palette.gridLine),
          ),
        ),
      ),
      menuChildren: [
        Container(
          width: 250,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            children: [
              Text(
                store ? s.headerStoreTitle : s.headerTestTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppFonts.title,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: palette.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                store ? s.headerStoreText : s.headerTestText,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: palette.ink),
              ),
              const SizedBox(height: 10),
              QrCodeView('${widget.invite.link}', label: s.headerScan),
              const SizedBox(height: 8),
              Text(
                s.headerScan,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: palette.ink),
              ),
              TextButton(
                onPressed: _copy,
                child: Text(_copied ? s.linkCopied : s.copyLink),
              ),
            ],
          ),
        ),
      ],
      builder: (context, menu, _) => FilledButton(
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFC93A3A),
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: Text(
          store ? s.storeInviteYes : s.headerTest,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class _LanguageButton extends StatelessWidget {
  const _LanguageButton();

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final current = context.s.language;
    return MenuAnchor(
      alignmentOffset: const Offset(0, 8),
      menuChildren: [
        for (final language in AppLanguage.values)
          if (language != AppLanguage.system)
            MenuItemButton(
              onPressed: () => settings.language = language,
              leadingIcon: LanguageFlag(language),
              trailingIcon: language == current
                  ? const Icon(Icons.check, size: 18)
                  : null,
              child: Text(language.nativeName!),
            ),
      ],
      builder: (context, menu, _) => IconButton.outlined(
        tooltip: context.s.languageTitle,
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: LanguageFlag(current, width: 24),
      ),
    );
  }
}

/// QR code de [data], sempre escuro sobre branco, para a câmera ler em
/// qualquer tema.
class QrCodeView extends StatelessWidget {
  const QrCodeView(this.data, {super.key, required this.label});

  final String data;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    image: true,
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(14),
      child: CustomPaint(
        size: const Size.square(138),
        painter: _QrPainter(data),
      ),
    ),
  );
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.data);

  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    final image = QrImage(QrCode(payload: QrPayload.fromString(data)));
    final cell = size.width / image.moduleCount;
    // Um desenho só, para não sobrar fresta entre os quadradinhos.
    final path = Path();
    for (var y = 0; y < image.moduleCount; y++) {
      for (var x = 0; x < image.moduleCount; x++) {
        if (image.isDark(y, x)) {
          path.addRect(Rect.fromLTWH(x * cell, y * cell, cell, cell));
        }
      }
    }
    canvas.drawPath(path, Paint()..color = const Color(0xFF1C2333));
  }

  @override
  bool shouldRepaint(_QrPainter old) => data != old.data;
}
