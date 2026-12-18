import 'dart:math';

import '../models/visit.dart';

/// Contract for pushing a visit to a remote (or fake) endpoint.
abstract class SyncClient {
  Future<void> upload(Visit visit);
}

/// Local stub that simulates a flaky field network.
///
/// Failures are deterministic via [failurePlan] so tests can assert retry
/// behaviour. In the app, a random failure rate mimics spotty signal.
class FakeSyncClient implements SyncClient {
  FakeSyncClient({
    this.delay = const Duration(milliseconds: 400),
    this.failureRate = 0.35,
    List<bool>? failurePlan,
    this.onAttempt,
    Random? random,
  })  : _failurePlan =
            failurePlan == null ? null : List<bool>.from(failurePlan),
        _random = random ?? Random();

  final Duration delay;
  final double failureRate;
  final List<bool>? _failurePlan;
  final void Function(Visit visit, int attemptIndex)? onAttempt;
  final Random _random;

  int attemptCount = 0;

  /// When true every upload fails, as if the phone had no signal.
  /// Driven by the "Offline" switch in the app bar.
  bool offline = false;

  @override
  Future<void> upload(Visit visit) async {
    final attemptIndex = attemptCount;
    attemptCount += 1;
    onAttempt?.call(visit, attemptIndex);

    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }

    if (offline) {
      throw SyncException('No signal (offline mode is on)');
    }

    final shouldFail = _nextShouldFail(attemptIndex);
    if (shouldFail) {
      throw SyncException(
        'Network unavailable while syncing "${visit.shopName}"',
      );
    }
  }

  bool _nextShouldFail(int attemptIndex) {
    final plan = _failurePlan;
    if (plan != null) {
      if (attemptIndex < plan.length) {
        return plan[attemptIndex];
      }
      return false;
    }

    // Real randomness: the clock-based version always failed on web, where
    // DateTime only has millisecond precision.
    return _random.nextDouble() < failureRate;
  }
}

class SyncException implements Exception {
  SyncException(this.message);
  final String message;

  @override
  String toString() => message;
}
