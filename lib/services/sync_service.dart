import '../models/visit.dart';
import 'sync_client.dart';
import 'visit_store.dart';

typedef VisitsChanged = void Function(List<Visit> visits);

/// Syncs pending visits with retries. Local storage is the source of truth.
class SyncService {
  SyncService({
    required this._store,
    required this._client,
    this.maxAttempts = 3,
    this.baseRetryDelay = const Duration(milliseconds: 250),
  });

  final VisitStore _store;
  final SyncClient _client;
  final int maxAttempts;
  final Duration baseRetryDelay;

  bool _syncing = false;
  VisitsChanged? onVisitsChanged;

  bool get isSyncing => _syncing;

  /// Loads visits and recovers any left in `syncing` by an interrupted run
  /// (e.g. the app was killed mid-upload), so they are retried, not stranded.
  Future<List<Visit>> loadVisits() async {
    final visits = await _store.loadAll();
    if (_syncing || !visits.any((v) => v.syncStatus == SyncStatus.syncing)) {
      return visits;
    }

    final recovered = visits
        .map((v) => v.syncStatus == SyncStatus.syncing
            ? v.copyWith(syncStatus: SyncStatus.pending)
            : v)
        .toList();
    await _store.saveAll(recovered);
    return recovered;
  }

  Future<Visit> addVisit(Visit visit) async {
    await _store.upsert(visit);
    final all = await _store.loadAll();
    onVisitsChanged?.call(all);
    return visit;
  }

  Future<List<Visit>> syncPending() async {
    if (_syncing) {
      return _store.loadAll();
    }

    _syncing = true;
    try {
      var visits = await _store.loadAll();
      final attempted = <String>{};

      // Keep going while there is work we haven't tried in this run, so a
      // visit logged mid-sync is picked up instead of waiting for a trigger.
      while (true) {
        final next = visits
            .where((v) => v.needsSync && !attempted.contains(v.id))
            .toList();
        if (next.isEmpty) break;
        for (final visit in next) {
          attempted.add(visit.id);
          visits = await _syncOne(visit);
        }
        visits = await _store.loadAll();
      }

      return visits;
    } finally {
      _syncing = false;
    }
  }

  Future<List<Visit>> _syncOne(Visit visit) async {
    var current = visit.copyWith(syncStatus: SyncStatus.syncing);
    await _persist(current);

    // Each sync round gets a fresh budget of [maxAttempts]; the visit keeps a
    // running total across rounds so a manual retry really calls the endpoint.
    var roundAttempts = 0;
    var totalAttempts = visit.syncAttempts;
    Object? lastError;

    while (roundAttempts < maxAttempts) {
      roundAttempts += 1;
      totalAttempts += 1;
      try {
        await _client.upload(current);
        current = current.copyWith(
          syncStatus: SyncStatus.synced,
          syncAttempts: totalAttempts,
          clearLastSyncError: true,
        );
        return _persist(current);
      } catch (error) {
        lastError = error;
        if (roundAttempts < maxAttempts) {
          await Future<void>.delayed(baseRetryDelay * roundAttempts);
        }
      }
    }

    current = current.copyWith(
      syncStatus: SyncStatus.failed,
      syncAttempts: totalAttempts,
      lastSyncError: lastError?.toString() ?? 'Unknown sync error',
    );
    return _persist(current);
  }

  Future<List<Visit>> _persist(Visit visit) async {
    await _store.upsert(visit);
    final all = await _store.loadAll();
    onVisitsChanged?.call(all);
    return all;
  }
}
