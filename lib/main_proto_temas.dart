import 'package:material_ui/material_ui.dart';

import 'main.dart';
import 'storage/key_value_store.dart';
import 'ui/customize_screen.dart';
import 'ui/style/board_style.dart';

/// Protótipo da tela Personalizar: o app de verdade com uma faixa em cima
/// para trocar de fase e mostrar a futura aba de dados.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _Proto());
}

class _Proto extends StatelessWidget {
  const _Proto();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, fontFamily: 'Nunito'),
      home: Scaffold(
        backgroundColor: const Color(0xFF23273A),
        body: SafeArea(
          child: Column(
            children: [
              const _Bar(),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final phone = c.maxWidth > 560 && c.maxHeight > 560;
                    final size = phone
                        ? Size(412, (c.maxHeight - 24).clamp(0, 880))
                        : c.biggest;
                    return Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(phone ? 32 : 0),
                        child: SizedBox.fromSize(
                          size: size,
                          child: MediaQuery(
                            data: MediaQuery.of(context).copyWith(
                              size: size,
                              padding: EdgeInsets.zero,
                              viewPadding: EdgeInsets.zero,
                            ),
                            child: LudoApp(
                              store: _store,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final _store = MemoryStore()..write('ludo.language', 'pt');

class _Bar extends StatelessWidget {
  const _Bar();

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white, fontSize: 14);
    return ListenableBuilder(
      listenable: Listenable.merge([releasePhase, showDiceTab]),
      builder: (context, _) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 14,
          runSpacing: 4,
          children: [
            SegmentedButton<ReleasePhase>(
              segments: const [
                ButtonSegment(value: ReleasePhase.beta, label: Text('Beta')),
                ButtonSegment(
                  value: ReleasePhase.launch,
                  label: Text('Lançamento'),
                ),
              ],
              selected: {releasePhase.value},
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                foregroundColor: Colors.white,
                selectedForegroundColor: const Color(0xFF23273A),
                selectedBackgroundColor: Colors.white,
              ),
              onSelectionChanged: (v) => releasePhase.value = v.first,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Aba Dados', style: white),
                const SizedBox(width: 6),
                Switch(
                  value: showDiceTab.value,
                  onChanged: (v) => showDiceTab.value = v,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
