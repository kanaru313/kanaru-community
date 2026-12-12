import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanaru/src/platform/state/settings_providers.dart';
import 'package:kanaru/src/playback/state/playback_providers.dart';
import 'package:kanaru/src/playback/state/playback_settings_providers.dart';
import 'package:kanaru/src/playback/state/player_controller.dart';
import 'package:kanaru/src/playback/ui/sound/sound_speed_binding.dart';
import 'package:kanaru_ui/kanaru_ui.dart';

import '../../../support/memory_settings_store.dart';
import 'sound_test_host.dart';

/// A controller whose speed command always fails.
class _FailingController extends Fake implements PlayerController {
  int calls = 0;

  @override
  Future<void> setSpeed(double speed) async {
    calls++;
    throw StateError('engine gone');
  }
}

void main() {
  testWidgets(
    'once no command is left the setting wins over the wanted speed',
    (tester) async {
      final host = await pumpSound(tester, const SoundSpeedBinding());
      final gate = (await tester.runAsync(() async => Completer<void>()))!;
      host.h.engine.speedGate = gate.future;
      await tester.runAsync(
        () => tester.tap(find.widgetWithText(KChip, '1.5×')),
      );
      await tester.pump();
      expect(sliderOf(tester).value, 1.5, reason: 'wanted while it is busy');
      // Something else (a media client) sets another speed meanwhile.
      await tester.runAsync(
        () async => host.container.read(speedProvider.notifier).set(0.8),
      );
      await tester.pump();
      expect(sliderOf(tester).value, 1.5, reason: 'still busy: the wanted one');
      await host.run(tester, () async => gate.complete());
      await tester.pump();
      await tester.pump();
      expect(sliderOf(tester).value, 0.8, reason: 'never stuck on the wanted');
    },
  );

  testWidgets('a failed speed command is logged, not thrown, and the number '
      'goes back to the setting', (tester) async {
    final failing = _FailingController();
    await pumpPlain(
      tester,
      ProviderScope(
        overrides: [
          playerControllerProvider.overrideWithValue(failing),
          settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        ],
        child: const SoundSpeedBinding(),
      ),
    );
    await tester.tap(find.widgetWithText(KChip, '1.5×'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(failing.calls, 1);
    expect(tester.takeException(), isNull);
    expect(sliderOf(tester).value, 1, reason: 'the setting is still 1x');
  });

  testWidgets('keys held down in one frame send absolute speeds in order', (
    tester,
  ) async {
    final host = await pumpSound(tester, const SoundSpeedBinding());
    final base = host.h.engine.speeds.length;
    final box = tester.getRect(find.byType(KSlider));
    await tester.tapAt(Offset(box.left + box.width / 3, box.center.dy));
    await tester.pump();
    await host.run(tester, () async {
      await simulateKeyDownEvent(LogicalKeyboardKey.arrowRight);
      await simulateKeyDownEvent(LogicalKeyboardKey.arrowRight);
    });
    await simulateKeyUpEvent(LogicalKeyboardKey.arrowRight);
    final sent = host.h.engine.speeds.sublist(base);
    expect(sent.last, closeTo(1.1, 1e-9));
    expect(sliderOf(tester).value, closeTo(1.1, 1e-9));
  });
}
