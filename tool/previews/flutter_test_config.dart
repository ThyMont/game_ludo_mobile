import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// Os testes leem os textos em português: o "celular" dos testes fica em
/// pt-BR, e o idioma automático escolhe o português.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .localesTestValue = const [
    Locale('pt', 'BR'),
  ];
  await testMain();
}
