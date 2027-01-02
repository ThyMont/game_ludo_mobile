import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/app_version.dart';
import 'package:ludo/main.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  test('junta o nome da versão e o número do build', () {
    expect(formatAppVersion('0.1.0', '2'), '0.1.0 (2)');
    expect(formatAppVersion('0.1.0-dev', '2'), '0.1.0-dev (2)');
    expect(formatAppVersion('0.1.0', ''), '0.1.0');
    expect(formatAppVersion('', ''), isNull);
  });

  test('a versão curta tira só o número do build', () {
    expect(shortAppVersion('0.1.0 (4)'), '0.1.0');
    expect(shortAppVersion('0.1.0-dev (12)'), '0.1.0-dev');
    expect(shortAppVersion('0.1.0'), '0.1.0');
  });

  testWidgets('a tela inicial mostra a versão do pacote, sem o build', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'V-Ludo',
      packageName: 'com.thymont.ludo',
      version: '1.2.3',
      buildNumber: '45',
      buildSignature: '',
    );
    await tester.pumpWidget(LudoApp(version: await readAppVersion()));
    expect(find.text('Versão 1.2.3'), findsOneWidget);
    expect(find.textContaining('(45)'), findsNothing);
  });

  testWidgets('sem a versão, a tela inicial não mostra a linha', (
    tester,
  ) async {
    await tester.pumpWidget(const LudoApp());
    expect(find.textContaining('Versão'), findsNothing);
  });
}
