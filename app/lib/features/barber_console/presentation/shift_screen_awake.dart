import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:proximo/core/device/screen_awake.dart';
import 'package:proximo/features/queue/domain/queue_types.dart';
import 'package:proximo/features/queue/presentation/queue_providers.dart';

/// Mantém a tela acesa enquanto o barbeiro [barberId] está em expediente, em atendimento ou em
/// pausa: com as mãos ocupadas, ele não tem como desbloquear o aparelho para ver a fila.
///
/// Fora do expediente, e assim que o console sai da tela (outra rota, conta trocada), a tela volta
/// a apagar normalmente. O status vem da fila pública, ou seja, do que o servidor registrou.
///
/// Lê [shopId] e [barberId] só ao montar: quem usa deve dar uma `key` com os dois, para que a troca
/// de barbearia ou de barbeiro monte o widget de novo.
class ShiftScreenAwake extends ConsumerStatefulWidget {
  const ShiftScreenAwake({
    required this.shopId,
    required this.barberId,
    required this.child,
    super.key,
  });

  final String shopId;
  final String barberId;
  final Widget child;

  @override
  ConsumerState<ShiftScreenAwake> createState() => _ShiftScreenAwakeState();
}

class _ShiftScreenAwakeState extends ConsumerState<ShiftScreenAwake> with WidgetsBindingObserver {
  late final ScreenAwakeSetter _setAwake;
  ProviderSubscription<bool>? _onShift;
  bool _keptOn = false;

  @override
  void initState() {
    super.initState();
    _setAwake = ref.read(screenAwakeProvider);
    WidgetsBinding.instance.addObserver(this);
    _listen();
  }

  void _listen() {
    _onShift = ref.listenManual<bool>(
      publicQueueProvider(widget.shopId).select(
        (queue) => (queue.value?.statusOf(widget.barberId) ?? BarberStatus.off) != BarberStatus.off,
      ),
      (_, onShift) => _apply(keepOn: onShift),
      fireImmediately: true,
    );
  }

  void _apply({required bool keepOn}) {
    if (keepOn == _keptOn) return;
    _keptOn = keepOn;
    unawaited(_setAwake(keepOn: keepOn));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // O navegador solta a trava quando a aba fica escondida, então ao voltar o pedido é refeito.
    // Onde a trava persiste (Android, iOS), repetir o pedido não muda nada.
    if (state == AppLifecycleState.resumed && _keptOn) unawaited(_setAwake(keepOn: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _onShift?.close();
    if (_keptOn) unawaited(_setAwake(keepOn: false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
