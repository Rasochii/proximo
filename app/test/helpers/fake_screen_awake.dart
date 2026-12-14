import 'dart:async';

/// Guarda os pedidos para manter a tela acesa, no lugar do plugin (que não existe nos testes).
final class FakeScreenAwake {
  /// Cada pedido, na ordem: `true` para manter acesa, `false` para liberar.
  final List<bool> calls = [];

  /// Se o aparelho aceita manter a tela acesa. Falso imita o navegador que recusa o pedido.
  bool accepts = true;

  /// Se preenchido, os pedidos de tela acesa esperam por ele antes de responder.
  Completer<void>? gate;

  /// Se a tela estaria acesa agora, pelo último pedido.
  bool get keptOn => calls.isNotEmpty && calls.last;

  Future<bool> set({required bool keepOn}) async {
    calls.add(keepOn);
    if (!keepOn) return true;
    await gate?.future;
    return accepts;
  }
}
