import 'dart:async';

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

  group('conferência pelo toque', () {
    // Um toque que não aciona nada no console: o nome da barbearia no topo.
    Future<void> touch(WidgetTester tester) async {
      await tester.tap(find.text('Barbearia do Zé'));
      await tester.pumpAndSettle();
    }

    testWidgets('se o navegador recusa, o próximo toque pede de novo', (tester) async {
      final awake = FakeScreenAwake()..accepts = false;
      await openConsole(tester, queue: queueWithZe('available'), screenAwake: awake);
      expect(awake.calls, [true]);

      awake.accepts = true;
      await touch(tester);
      expect(awake.calls, [true, true]);

      // Confirmada, a tela não é conferida a cada toque.
      await touch(tester);
      expect(awake.calls, [true, true]);
    });

    testWidgets('com a tela confirmada, confere de novo só depois do intervalo', (tester) async {
      var now = DateTime(2026, 10, 10, 9);
      final awake = FakeScreenAwake();
      await openConsole(
        tester,
        queue: queueWithZe('available'),
        screenAwake: awake,
        clock: () => now,
      );

      now = now.add(ShiftScreenAwake.recheckEvery - const Duration(seconds: 1));
      await touch(tester);
      expect(awake.calls, [true]);

      now = now.add(const Duration(seconds: 2));
      await touch(tester);
      expect(awake.calls, [true, true]);
    });

    testWidgets('fora do expediente, tocar não acende a tela', (tester) async {
      final awake = FakeScreenAwake();
      await openConsole(tester, screenAwake: awake);

      await touch(tester);

      expect(awake.calls, isEmpty);
    });
  });

  testWidgets('trava concedida depois de sair do console é solta', (tester) async {
    final awake = FakeScreenAwake()..gate = Completer<void>();
    await openConsole(tester, queue: queueWithZe('available'), screenAwake: awake);

    GoRouter.of(tester.element(find.byType(ShiftScreenAwake))).go('/');
    await tester.pumpAndSettle();
    expect(awake.calls, [true, false]);

    awake.gate!.complete();
    await tester.pump();

    expect(awake.calls, [true, false, false]);
  });

  testWidgets('expediente que recomeça com um pedido no caminho pede de novo', (tester) async {
    final awake = FakeScreenAwake()..gate = Completer<void>();
    final (:docs, backend: _) = await openConsole(
      tester,
      queue: queueWithZe('available'),
      screenAwake: awake,
    );

    docs.emit(consoleQueue, queueWithZe('available')..['barbers'] = <Object?>[]);
    await tester.pump();
    docs.emit(consoleQueue, queueWithZe('available'));
    await tester.pump();
    expect(awake.calls, [true, false]);

    awake.gate!.complete();
    await tester.pump();

    expect(awake.calls, [true, false, true]);
  });
}
