import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter/widgets.dart';

import 'ui/fonts.dart';

/// Endereços do servidor de testes, que também entrega o jogo na web.
const _testHosts = {'dev.vludo.com.br', 'vludo-server-dev.fly.dev'};

/// O app é o de testes (V-Ludo Dev, ou a página do servidor de testes)?
bool get isTestEnvironment =>
    kIsWeb ? isTestAddress(Uri.base) : appFlavor == 'dev';

bool isTestAddress(Uri page) => _testHosts.contains(page.host);

/// Faixa fina no alto de todas as telas, para ninguém confundir o ambiente
/// de testes com o jogo oficial. As telas ficam com o espaço abaixo dela.
class TestEnvironmentFrame extends StatelessWidget {
  const TestEnvironmentFrame({super.key, required this.child});

  final Widget child;

  static const label = 'Ambiente de testes';
  static const _height = 18.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final strip = media.padding.top + _height;
    return Column(
      children: [
        Container(
          width: double.infinity,
          height: strip,
          color: const Color(0xFFFFC933),
          alignment: Alignment.bottomCenter,
          child: const SizedBox(
            height: _height,
            child: Center(
              child: Text(
                label,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: AppFonts.body,
                  fontSize: 12,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2B2200),
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery(
            data: media
                .removePadding(removeTop: true)
                .copyWith(
                  size: Size(media.size.width, media.size.height - strip),
                  viewPadding: media.viewPadding.copyWith(top: 0),
                ),
            child: child,
          ),
        ),
      ],
    );
  }
}
