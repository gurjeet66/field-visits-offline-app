import 'package:field_visits/models/visit.dart';
import 'package:field_visits/services/sync_client.dart';
import 'package:field_visits/services/sync_service.dart';
import 'package:field_visits/services/visit_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Visit _visit({
  String id = 'visit-1',
  SyncStatus status = SyncStatus.pending,
}) {
  return Visit(
    id: id,
    shopName: 'Corner Mart',
    outcome: VisitOutcome.open,
    note: 'Owner was restocking.',
    visitedAt: DateTime(2026, 3, 18, 10, 30),
    syncStatus: status,
  );
}

Future<SyncService> _service({
  required List<bool> failurePlan,
  int maxAttempts = 3,
}) async {
  SharedPreferences.setMockInitialValues({});
  final store = VisitStore(prefs: await SharedPreferences.getInstance());
  final client = FakeSyncClient(
    delay: Duration.zero,
    failurePlan: failurePlan,
  );
  return SyncService(
    store: store,
    client: client,
    maxAttempts: maxAttempts,
    baseRetryDelay: Duration.zero,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SyncService', () {
    test('retries after failures and marks visit synced', () async {
      final service = await _service(
        // fail, fail, then succeed
        failurePlan: [true, true, false],
      );
      await service.addVisit(_visit());
      await service.syncPending();

      final visits = await service.loadVisits();
      expect(visits, hasLength(1));
      expect(visits.first.syncStatus, SyncStatus.synced);
      expect(visits.first.syncAttempts, 3);
      expect(visits.first.lastSyncError, isNull);
    });

    test('marks visit failed after exhausting retries', () async {
      final service = await _service(
        failurePlan: [true, true, true],
        maxAttempts: 3,
      );
      await service.addVisit(_visit(id: 'visit-fail'));
      await service.syncPending();

      final visits = await service.loadVisits();
      expect(visits.single.syncStatus, SyncStatus.failed);
      expect(visits.single.syncAttempts, 3);
      expect(visits.single.lastSyncError, contains('Network unavailable'));
    });

    test('persists visits across store reloads', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = VisitStore(prefs: prefs);

      await store.upsert(_visit());
      final reloaded = VisitStore(prefs: prefs);
      final visits = await reloaded.loadAll();

      expect(visits.single.shopName, 'Corner Mart');
      expect(visits.single.syncStatus, SyncStatus.pending);
    });

    test('a later sync retries a visit that already failed', () async {
      final service = await _service(
        // round 1: fail x3 -> failed; round 2: succeeds first try
        failurePlan: [true, true, true, false],
      );
      await service.addVisit(_visit(id: 'visit-retry'));

      await service.syncPending();
      expect((await service.loadVisits()).single.syncStatus, SyncStatus.failed);

      await service.syncPending();
      final visit = (await service.loadVisits()).single;
      expect(visit.syncStatus, SyncStatus.synced);
      expect(visit.syncAttempts, 4);
      expect(visit.lastSyncError, isNull);
    });

    test('recovers a visit stuck in syncing after a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      // Simulate the app being killed mid-upload.
      await VisitStore(prefs: prefs)
          .upsert(_visit(id: 'visit-stuck', status: SyncStatus.syncing));

      // "Restart": fresh service over the same storage.
      final service = SyncService(
        store: VisitStore(prefs: prefs),
        client: FakeSyncClient(delay: Duration.zero, failurePlan: [false]),
        baseRetryDelay: Duration.zero,
      );

      final loaded = await service.loadVisits();
      expect(loaded.single.syncStatus, SyncStatus.pending);

      await service.syncPending();
      expect(
        (await service.loadVisits()).single.syncStatus,
        SyncStatus.synced,
      );
    });

    test('offline switch fails every sync; turning it off lets visits sync',
        () async {
      SharedPreferences.setMockInitialValues({});
      final store = VisitStore(prefs: await SharedPreferences.getInstance());
      final client = FakeSyncClient(delay: Duration.zero, failureRate: 0)
        ..offline = true;
      final service = SyncService(
        store: store,
        client: client,
        baseRetryDelay: Duration.zero,
      );

      await service.addVisit(_visit(id: 'visit-offline'));
      await service.syncPending();
      var visit = (await service.loadVisits()).single;
      expect(visit.syncStatus, SyncStatus.failed);
      expect(visit.lastSyncError, contains('offline'));
      expect(client.attemptCount, 3, reason: 'retried 3 times before giving up');

      client.offline = false;
      await service.syncPending();
      visit = (await service.loadVisits()).single;
      expect(visit.syncStatus, SyncStatus.synced);
      expect(visit.lastSyncError, isNull);
    });

    test('a visit logged during a sync is synced in the same run', () async {
      SharedPreferences.setMockInitialValues({});
      final store = VisitStore(prefs: await SharedPreferences.getInstance());
      late final SyncService service;
      Future<void>? addedMidSync;
      final client = FakeSyncClient(
        delay: Duration.zero,
        failurePlan: [false, false],
        onAttempt: (visit, attempt) {
          if (attempt == 0) {
            addedMidSync = service.addVisit(_visit(id: 'visit-2'));
          }
        },
      );
      service = SyncService(
        store: store,
        client: client,
        baseRetryDelay: Duration.zero,
      );

      await service.addVisit(_visit(id: 'visit-1'));
      await service.syncPending();
      await addedMidSync;

      final visits = await service.loadVisits();
      expect(visits, hasLength(2));
      expect(visits.every((v) => v.syncStatus == SyncStatus.synced), isTrue);
    });

    test('concurrent saves never drop a visit', () async {
      SharedPreferences.setMockInitialValues({});
      final store = VisitStore(prefs: await SharedPreferences.getInstance());

      await Future.wait([
        for (var i = 0; i < 10; i++) store.upsert(_visit(id: 'visit-$i')),
      ]);

      expect(await store.loadAll(), hasLength(10));
    });

    test('skips already synced visits', () async {
      final service = await _service(failurePlan: [false]);
      await service.addVisit(_visit(status: SyncStatus.synced));
      await service.syncPending();

      final after = await service.loadVisits();
      expect(after.single.syncStatus, SyncStatus.synced);
      expect(after.single.syncAttempts, 0);
    });
  });
}
