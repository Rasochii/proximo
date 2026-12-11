import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Mantém a tela do aparelho acesa ([keepOn] verdadeiro) ou devolve ao sistema a decisão de
/// apagá-la. Nunca lança: uma tela que apaga sozinha incomoda, mas não pode derrubar o console.
typedef ScreenAwakeSetter = Future<void> Function({required bool keepOn});

/// Em testes, sobrescreva com um fake: o plugin não existe fora do aparelho.
final screenAwakeProvider = Provider<ScreenAwakeSetter>((ref) => _setWithPlugin);

Future<void> _setWithPlugin({required bool keepOn}) async {
  try {
    await WakelockPlus.toggle(enable: keepOn);
  } on Object catch (error, stack) {
    // No navegador o pedido pode ser recusado (aba em segundo plano, sem suporte). Fica o registro.
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'screen_awake',
        context: ErrorDescription('ao ${keepOn ? 'manter' : 'liberar'} a tela acesa'),
        silent: true,
      ),
    );
  }
}
