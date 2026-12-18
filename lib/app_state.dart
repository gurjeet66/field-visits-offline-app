import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'models/visit.dart';
import 'services/photo_store.dart';
import 'services/sync_client.dart';
import 'services/sync_service.dart';

/// App-wide visit list + sync orchestration for the two screens.
class AppState extends ChangeNotifier {
  AppState({
    required this._syncService,
    Uuid? uuid,
    this.autoRetryInterval,
    PhotoStore? photoStore,
    FakeSyncClient? networkSimulator,
  })  : _uuid = uuid ?? const Uuid(),
        _photoStore = photoStore,
        _networkSimulator = networkSimulator {
    _syncService.onVisitsChanged = (visits) {
      _visits = _todays(visits);
      notifyListeners();
    };
  }

  final SyncService _syncService;
  final Uuid _uuid;
  final PhotoStore? _photoStore;
  final FakeSyncClient? _networkSimulator;

  /// How often to retry unsynced visits in the background. Null disables it
  /// (used in widget tests so no timer is left pending).
  final Duration? autoRetryInterval;
  Timer? _retryTimer;

  List<Visit> _visits = [];
  bool _loading = true;
  String? _error;

  List<Visit> get visits => List.unmodifiable(_visits);
  bool get loading => _loading;
  String? get error => _error;
  bool get isSyncing => _syncService.isSyncing;

  /// Whether the form should offer a shop-front photo.
  bool get photosEnabled => _photoStore?.isAvailable ?? false;

  /// Full path of a visit's photo, or null if it has none.
  String? photoPathFor(Visit visit) => _photoStore?.pathFor(visit.photoFile);

  /// The "Offline" switch is only shown when running against the fake server.
  bool get canSimulateOffline => _networkSimulator != null;
  bool get simulateOffline => _networkSimulator?.offline ?? false;

  void setSimulateOffline(bool value) {
    final simulator = _networkSimulator;
    if (simulator == null || simulator.offline == value) return;
    simulator.offline = value;
    notifyListeners();
    if (!value) {
      // Signal is back: push everything that's waiting straight away.
      // ignore: unawaited_futures
      _syncService.syncPending();
    }
  }

  int get pendingCount =>
      _visits.where((v) => v.needsSync || v.syncStatus == SyncStatus.syncing).length;

  Future<void> bootstrap() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final all = await _syncService.loadVisits();
      _visits = _todays(all);
      _loading = false;
      notifyListeners();
      _startAutoRetry();
      await _syncService.syncPending();
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> logVisit({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
    String? photoSourcePath,
  }) async {
    final id = _uuid.v4();
    String? photoFile;
    final photoStore = _photoStore;
    if (photoSourcePath != null && photoStore != null && photoStore.isAvailable) {
      try {
        photoFile = await photoStore.save(photoSourcePath, id);
      } catch (e) {
        // Never lose the visit because the photo couldn't be copied.
        debugPrint('Could not save photo for visit $id: $e');
      }
    }
    final visit = Visit(
      id: id,
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      visitedAt: DateTime.now(),
      syncStatus: SyncStatus.pending,
      photoFile: photoFile,
    );
    await _syncService.addVisit(visit);
    // Sync in the background so the UI never waits on the network.
    // ignore: unawaited_futures
    _syncService.syncPending();
  }

  Future<void> retrySync() async {
    await _syncService.syncPending();
  }

  void _startAutoRetry() {
    final interval = autoRetryInterval;
    if (interval == null || _retryTimer != null) return;
    _retryTimer = Timer.periodic(interval, (_) {
      if (_syncService.isSyncing) return;
      if (_visits.any((v) => v.needsSync)) {
        _syncService.syncPending();
      }
    });
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  List<Visit> _todays(List<Visit> all) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return all
        .where((v) =>
            !v.visitedAt.isBefore(start) && v.visitedAt.isBefore(end))
        .toList()
      ..sort((a, b) => b.visitedAt.compareTo(a.visitedAt));
  }
}
