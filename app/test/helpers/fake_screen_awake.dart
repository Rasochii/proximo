/// Guarda os pedidos para manter a tela acesa, no lugar do plugin (que não existe nos testes).
final class FakeScreenAwake {
  /// Cada pedido, na ordem: `true` para manter acesa, `false` para liberar.
  final List<bool> calls = [];

  /// Se a tela estaria acesa agora, pelo último pedido.
  bool get keptOn => calls.isNotEmpty && calls.last;

  Future<void> set({required bool keepOn}) async => calls.add(keepOn);
}
