import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/model/pairing_throttle.dart';

void main() {
  group('PairingThrottle', () {
    test('allows up to the cap, then refuses', () {
      final throttle = PairingThrottle(maxPerWindow: 3);
      final start = DateTime.utc(2026, 12, 7, 12);

      expect(throttle.tryAcquire(start), isTrue);
      expect(
          throttle.tryAcquire(start.add(const Duration(seconds: 1))), isTrue);
      expect(
          throttle.tryAcquire(start.add(const Duration(seconds: 2))), isTrue);
      // The fourth attempt inside the same minute is the first refusal.
      expect(
          throttle.tryAcquire(start.add(const Duration(seconds: 3))), isFalse);
      expect(throttle.recentAttempts, 3);
    });

    test('the window slides: old attempts expire and make room', () {
      final throttle = PairingThrottle(
        maxPerWindow: 2,
        window: const Duration(minutes: 1),
      );
      final start = DateTime.utc(2026, 12, 7, 12);

      expect(throttle.tryAcquire(start), isTrue);
      expect(
          throttle.tryAcquire(start.add(const Duration(seconds: 30))), isTrue);
      expect(
        throttle.tryAcquire(start.add(const Duration(seconds: 40))),
        isFalse,
        reason: 'the window is full',
      );

      // 61 s after the first attempt it has left the window; one slot frees.
      expect(
        throttle.tryAcquire(start.add(const Duration(seconds: 61))),
        isTrue,
      );
      // …and the second attempt (30 s in) is still inside.
      expect(
        throttle.tryAcquire(start.add(const Duration(seconds: 62))),
        isFalse,
      );
    });

    test('a refused attempt does not push the refusal further out', () {
      // If refusals were recorded, a flood would keep the window full forever
      // even after the attacker stopped: the refusal must be inert.
      final throttle =
          PairingThrottle(maxPerWindow: 1, window: const Duration(seconds: 10));
      final start = DateTime.utc(2026, 12, 7, 12);

      expect(throttle.tryAcquire(start), isTrue);
      expect(
          throttle.tryAcquire(start.add(const Duration(seconds: 5))), isFalse);
      expect(
          throttle.tryAcquire(start.add(const Duration(seconds: 8))), isFalse);
      expect(throttle.recentAttempts, 1, reason: 'refusals record nothing');

      // 11 s after the accepted attempt it has expired, and the next one lands.
      expect(
          throttle.tryAcquire(start.add(const Duration(seconds: 11))), isTrue);
    });

    test('the default cap is the one SyncLimits documents', () {
      // The constant and the class must not drift apart: the limits file
      // promises 8 per rolling minute, and this is the only enforcer.
      expect(PairingThrottle().maxPerWindow, 8);
      expect(PairingThrottle().window, const Duration(minutes: 1));
    });
  });
}
