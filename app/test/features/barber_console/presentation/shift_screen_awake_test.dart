import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:proximo/features/barber_console/presentation/shift_screen_awake.dart';

import '../../../helpers/console_harness.dart';
import '../../../helpers/fake_screen_awake.dart';

void main() {
  testWidgets('fora do expediente, a tela apaga normalmente', (tester) async {
    final awake = FakeScreenAwake();
    await openConsole(tester, screenAwake: awake);

    expect(awake.calls, isEmpty);
  });

  testWidgets('em expediente, a tela fica acesa', (tester) async {
    final awake = FakeScreenAwake();
    await openConsole(tester, queue: queueWithZe('available'), screenAwake: awake);

    expect(awake.calls, [true]);
  });

  testWidgets('em pausa, a tela continua acesa', (tester) async {
    final awake = FakeScreenAwake();
    final (:docs, backend: _) = await openConsole(
      tester,
      queue: queueWithZe('available'),
      screenAwake: awake,
    );

    docs.emit(consoleQueue, queueWithZe('paused'));
    await tester.pumpAndSettle();

    expect(awake.calls, [true]);
  });

  testWidgets('segue o expediente registrado no servidor: começa e termina', (tester) async {
    final awake = FakeScreenAwake();
    final (:docs, backend: _) = await openConsole(tester, screenAwake: awake);

    docs.emit(consoleQueue, queueWithZe('available'));
    await tester.pumpAndSettle();
    expect(awake.keptOn, isTrue);

    // Encerrado o expediente, o barbeiro some da fila pública.
    docs.emit(consoleQueue, queueWithZe('available')..['barbers'] = <Object?>[]);
    await tester.pumpAndSettle();

    expect(awake.calls, [true, false]);
  });

  testWidgets('ao sair do console, a tela volta a apagar', (tester) async {
    final awake = FakeScreenAwake();
    await openConsole(tester, queue: queueWithZe('available'), screenAwake: awake);

    GoRouter.of(tester.element(find.byType(ShiftScreenAwake))).go('/');
    await tester.pumpAndSettle();

    expect(awake.calls, [true, false]);
  });

  testWidgets('ao voltar para o app em expediente, pede de novo a tela acesa', (tester) async {
    final awake = FakeScreenAwake();
    await openConsole(tester, queue: queueWithZe('available'), screenAwake: awake);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(awake.calls, [true, true]);
  });

  testWidgets('fora do expediente, voltar para o app não acende a tela', (tester) async {
    final awake = FakeScreenAwake();
    await openConsole(tester, screenAwake: awake);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(awake.calls, isEmpty);
  });
}
