import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:proximo/core/config/clock.dart';
import 'package:proximo/core/device/screen_awake.dart';
import 'package:proximo/features/queue/domain/queue_types.dart';
import 'package:proximo/features/queue/presentation/queue_providers.dart';

/// Mantém a tela acesa enquanto o barbeiro [barberId] está em expediente, em atendimento ou em
/// pausa: com as mãos ocupadas, ele não tem como desbloquear o aparelho para ver a fila.
///
/// Fora do expediente, e assim que o console sai da tela (outra rota, conta trocada), a tela volta
/// a apagar normalmente. O status vem da fila pública, ou seja, do que o servidor registrou.
///
/// O navegador pode recusar o pedido (alguns exigem um toque antes) ou soltar a trava com a aba à
/// vista (economia de bateria). Por isso, em expediente, um toque no console confere de novo: a cada
/// toque enquanto a tela não estiver confirmada, e no máximo a cada [recheckEvery] depois disso. O
/// barbeiro toca o tempo todo ("Próximo!", "Desfazer"), e o toque é o gesto que o navegador exige.
///
/// A trava do aparelho é uma só. Se dois destes widgets se cruzarem (o console sai e volta, ou troca
/// de barbearia em expediente), a liberação do que sai pode chegar depois do pedido do que entra; a
/// tela então fica sem trava até o próximo toque conferir.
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

  /// Intervalo mínimo entre conferências por toque com a tela já confirmada acesa.
  static const recheckEvery = Duration(seconds: 30);

  @override
  ConsumerState<ShiftScreenAwake> createState() => _ShiftScreenAwakeState();
}

class _ShiftScreenAwakeState extends ConsumerState<ShiftScreenAwake> with WidgetsBindingObserver {
  late final ScreenAwakeSetter _setAwake;
  late final DateTime Function() _now;
  ProviderSubscription<bool>? _onShift;

  /// Se o console quer a tela acesa (o barbeiro está em expediente).
  bool _keptOn = false;

  /// Quando o aparelho confirmou a tela acesa pela última vez; nulo se não confirmou.
  DateTime? _confirmedAt;
  bool _requesting = false;

  /// O expediente recomeçou com um pedido ainda no caminho: pedir de novo quando ele terminar.
  bool _requestAgain = false;

  @override
  void initState() {
    super.initState();
    _setAwake = ref.read(screenAwakeProvider);
    _now = ref.read(clockProvider);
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
    if (keepOn) {
      unawaited(_request());
    } else {
      _confirmedAt = null;
      _requestAgain = false;
      unawaited(_setAwake(keepOn: false));
    }
  }

  Future<void> _request() async {
    if (_requesting) {
      _requestAgain = true;
      return;
    }
    _requesting = true;
    final confirmed = await _setAwake(keepOn: true);
    _requesting = false;
    // O expediente acabou (ou o console saiu da tela) enquanto o pedido estava no caminho: a
    // liberação já foi enviada antes, e uma trava concedida agora precisa ser solta de novo.
    if (!mounted || !_keptOn) {
      if (confirmed) unawaited(_setAwake(keepOn: false));
      return;
    }
    _confirmedAt = confirmed ? _now() : null;
    // A resposta pode ser de antes de uma liberação: o pedido feito depois dela vale por si.
    if (_requestAgain) {
      _requestAgain = false;
      unawaited(_request());
    }
  }

  void _recheckOnTouch(PointerUpEvent _) {
    if (!_keptOn) return;
    final confirmedAt = _confirmedAt;
    if (confirmedAt != null && _now().difference(confirmedAt) < ShiftScreenAwake.recheckEvery) {
      return;
    }
    unawaited(_request());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // O navegador solta a trava quando a aba fica escondida, então ao voltar o pedido é refeito.
    // Onde a trava persiste (Android, iOS), repetir o pedido não muda nada.
    if (state == AppLifecycleState.resumed && _keptOn) unawaited(_request());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _onShift?.close();
    if (_keptOn) unawaited(_setAwake(keepOn: false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    // Só observa o toque: não o consome nem muda o que ele faz no console.
    behavior: HitTestBehavior.translucent,
    // Na subida, e não na descida: num toque, o navegador só conta o gesto quando o dedo sai.
    onPointerUp: _recheckOnTouch,
    child: widget.child,
  );
}
