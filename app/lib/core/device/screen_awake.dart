import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Deixa a tela do aparelho acesa ([keepOn] verdadeiro) ou devolve ao sistema a decisão de
/// apagá-la. Responde se o aparelho ficou mesmo no estado pedido: o navegador pode recusar, por
/// exemplo quando exige um toque antes. Pedir de novo o estado atual não muda nada.
///
/// Nunca lança: uma tela que apaga sozinha incomoda, mas não pode derrubar o console.
typedef ScreenAwakeSetter = Future<bool> Function({required bool keepOn});

/// Em testes, sobrescreva com um fake: o plugin não existe fora do aparelho.
final screenAwakeProvider = Provider<ScreenAwakeSetter>((ref) => _setWithPlugin);

Future<bool> _setWithPlugin({required bool keepOn}) async {
  try {
    if (await WakelockPlus.enabled != keepOn) await WakelockPlus.toggle(enable: keepOn);
    return await WakelockPlus.enabled == keepOn;
  } on Object catch (error, stack) {
    // Só aparece no console de depuração: o app ainda não tem telemetria de erros.
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'screen_awake',
        context: ErrorDescription('ao ${keepOn ? 'manter' : 'liberar'} a tela acesa'),
        silent: true,
      ),
    );
    return false;
  }
}
